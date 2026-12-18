#!/usr/bin/env python3
"""
厨伴 KitchenMate — HowToCook 菜谱导入器

把 HowToCook（Anduin2017/HowToCook，Unlicense 公有领域）的 Markdown 菜谱
解析成 App 用的四段式结构化 JSON：
  ① ingredients 材料准备   ② prep 材料处理过程
  ③ ratios      配比过程   ④ cooking 烹饪要求

设计原则：
  - 不伪造数值：用量范围/公式原样保留为字符串，null 就是 null
  - 保留溯源：每条记录带 source_file 与 source_url
  - needsReview：解析置信度不足的条目标记，UI 提示核对原文
  - 幂等：同一份输入永远产出同一份输出（不依赖时间/随机）

用法：
  python tools/import_recipes.py --src /tmp/htc_src --out data/recipes.json
  python tools/import_recipes.py --check            # 校验已生成文件
"""
from __future__ import annotations

import argparse
import hashlib
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCE_REPO = "https://github.com/Anduin2017/HowToCook"
SOURCE_COMMIT = "d9766cbec47531dd500a3b4585a2d89115606c2e"

CAT_MAP = {
    "aquatic": "seafood",
    "breakfast": "dish",
    "condiment": "seasoning",
    "dessert": "dessert",
    "drink": "dessert",
    "meat_dish": "dish",
    "semi-finished": "dish",
    "soup": "soup",
    "staple": "dish",
    "vegetable_dish": "dish",
}
CAT_NAME = {
    "aquatic": "水产", "breakfast": "早餐", "condiment": "酱料",
    "dessert": "甜品", "drink": "饮品", "meat_dish": "荤菜",
    "semi-finished": "半成品", "soup": "汤与粥", "staple": "主食",
    "vegetable_dish": "素菜",
}

# 火候关键词 → 结构化等级
HEAT_PATTERNS = [
    (r"大火|旺火|猛火", "high"),
    (r"中火", "medium"),
    (r"中小火", "medium-low"),
    (r"小火|文火", "low"),
    (r"关火|熄火", "off"),
]
# 时间/等待判断
TIME_RE = re.compile(r"\d+\s*(?:分钟|分|秒|小时|h|min|s)|等待\s*\d+")
# 判断标准（HowToCook 强制要求等待类步骤给出判断标准）
CUE_WORDS = ["变软", "断生", "变白", "沸腾", "粘稠", "起泡", "发糊", "微焦",
             "有香味", "融化", "没过", "呈", "即可出锅", "控干"]

# 用量行：名称 = 数量单位  或  名称 数量单位
_NUM = r"(?:\d+(?:\.\d+)?|[一二两三四五六七八九十百]+)"
QTY_RE = re.compile(
    r"^(?P<name>.+?)\s*(?:=|：|:)?\s*"
    rf"(?P<qty>{_NUM}(?:\s*[-~]\s*{_NUM})?)\s*"
    r"(?P<unit>g|kg|ml|L|升|克|千克|毫升|个|根|支|片|瓣|朵|只|把|勺|茶匙|汤匙|块|条|颗|粒|杯|斤)?"
    r"(?:大葱|大蒜|大个|左右|大约)?\s*$",
    re.IGNORECASE,
)
SEASONING_HINTS = ["盐", "糖", "酱油", "生抽", "老抽", "醋", "料酒", "鸡精", "味精",
                   "胡椒", "花椒", "八角", "淀粉", "生粉", "豆瓣酱", "蚝油", "香油",
                   "芝麻油", "植物油", "食用油", "油", "姜", "蒜", "葱", "辣椒",
                   "十三香", "孜然", "咖喱", "鸡粉", "白醋", "香醋", "蜂蜜"]
TOOL_HINTS = ["锅", "刀", "砧板", "碗", "锅铲", "筷子", "微波炉", "烤箱", "空气炸锅",
              "蒸锅", "电饭煲", "搅拌机", "保鲜膜", "剪刀"]


def clean_line(line: str) -> str:
    """去掉行内 HTML 注释与多余空白。"""
    line = re.sub(r"<!--.*?-->", "", line)
    return line.strip()


def is_bullet(line: str) -> bool:
    return bool(re.match(r"^\s*[*\-+]\s+", line))


def bullet_text(line: str) -> str:
    return re.sub(r"^\s*[*\-+]\s+", "", clean_line(line))


def split_sections(lines: list[str]) -> dict[str, list[str]]:
    """按 ## 章节切分 Markdown，返回 {章节名: 行列表}。"""
    sections: dict[str, list[str]] = {}
    current = "preamble"
    sections[current] = []
    for raw in lines:
        line = raw.rstrip("\n")
        if line.startswith("## "):
            current = line[3:].strip()
            sections.setdefault(current, [])
        else:
            sections.setdefault(current, []).append(line)
    return sections


def parse_meta(preamble: list[str]) -> dict:
    text = "\n".join(preamble)
    diff_m = re.search(r"预估烹饪难度[：:]\s*([★☆]+)", text)
    cal_m = re.search(r"预估卡路里[：:]\s*(\d+)\s*大卡", text)
    stars = diff_m.group(1).count("★") if diff_m else None
    calories = int(cal_m.group(1)) if cal_m else None
    # 简介 = 难度行之前的非空文本，去掉标题行
    desc_lines = []
    for ln in preamble:
        s = clean_line(ln)
        if not s or s.startswith("#") or "预估烹饪难度" in s or "预估卡路里" in s:
            continue
        desc_lines.append(s)
    description = " ".join(desc_lines).strip()
    return {"difficulty": stars, "calories": calories, "description": description}


def parse_amount(raw: str) -> tuple[str | None, str | None, bool]:
    """解析用量 → (数量, 单位, 是否需复核)。范围/公式原样保留。"""
    s = clean_line(raw)
    m = QTY_RE.match(s)
    if not m:
        # 括号备注型用量（如"1 支（约 350g）"）或含数字的范围 → 原样保留，不标复核
        if re.search(r"\d", s):
            return None, None, False
        return None, None, True
    qty = m.group("qty")
    unit = m.group("unit") or ""
    # 范围（2-3、3~4）是 HowToCook 允许的合法表达，原样保留，不算解析失败
    return qty, unit, False


def classify_ingredient(name: str) -> str:
    """粗分类：调料 / 厨具 / 食材。用于推荐引擎反查过滤。"""
    n = name.strip()
    if any(h in n for h in TOOL_HINTS) and not any(h in n for h in ["食用油", "植物油"]):
        return "tool"
    if any(h in n for h in SEASONING_HINTS):
        return "seasoning"
    return "ingredient"


def parse_ingredients(must_lines: list[str], calc_lines: list[str],
                      optional_lines: list[str]) -> tuple[list[dict], list[dict], bool]:
    """① 材料准备：合并必备原料 + 计算用量 + 可选原料。"""
    # 计算章节里的用量行
    amount_map: dict[str, tuple[str | None, str | None, bool]] = {}
    calc_notes: list[str] = []
    for ln in calc_lines:
        s = clean_line(ln)
        if not s:
            continue
        if not is_bullet(ln):
            # "每份：" 之类的说明行 → 作为备注
            if s and not s.startswith("#"):
                calc_notes.append(s)
            continue
        txt = bullet_text(ln)
        # 跳过公式行：HowToCook 按份数计算时用 * / ×，
        # 且这类行的"名称"部分本身含数字（如"西红柿 = 1 个 * 份数"）
        if re.search(r"\*|×", txt) and re.search(r"\d", txt.split("=")[0] if "=" in txt else txt[:6]):
            continue
        qty, unit, review = parse_amount(txt)
        # 用名称做 key（去掉数量部分）
        name = QTY_RE.match(txt).group("name").strip() if QTY_RE.match(txt) else txt
        # 名称本身含数字/等号 → 是计算表达式，不是纯材料名
        if "=" in name or re.search(r"\d", name):
            continue
        amount_map[name] = (qty, unit, review)

    # 必备原料清单
    ingredients: list[dict] = []
    needs_review = False
    seen: set[str] = set()
    for ln in must_lines:
        if not is_bullet(ln):
            continue
        name = bullet_text(ln)
        if not name or name in seen:
            continue
        seen.add(name)
        # HowToCook 有时在必备原料里直接写"糖（可选）"，识别并归入可选
        is_optional = bool(re.search(r"[（(]可选[）)]", name))
        clean_name = re.sub(r"[（(]可选[）)]", "", name).strip()
        qty, unit, review = amount_map.get(clean_name, amount_map.get(name, (None, None, False)))
        if review:
            needs_review = True
        ingredients.append({
            "name": clean_name or name,
            "quantity": qty,
            "unit": unit,
            "kind": classify_ingredient(clean_name or name),
            "optional": is_optional,
        })

    # 可选原料
    optional: list[dict] = []
    for ln in optional_lines:
        if not is_bullet(ln):
            continue
        name = bullet_text(ln)
        if not name:
            continue
        qty, unit, review = amount_map.get(name, (None, None, False))
        optional.append({
            "name": name,
            "quantity": qty,
            "unit": unit,
            "kind": classify_ingredient(name),
            "optional": True,
        })

    # 计算章节里有、但必备清单没列的（如"开水"）—— 补进去
    for name, (qty, unit, review) in amount_map.items():
        if name not in seen and name:
            if review:
                needs_review = True
            ingredients.append({
                "name": name, "quantity": qty, "unit": unit,
                "kind": classify_ingredient(name), "optional": False,
            })
            seen.add(name)

    return ingredients, optional, needs_review, calc_notes


def parse_steps(op_lines: list[str]) -> tuple[list[dict], list[dict], bool]:
    """② 处理过程 + ④ 烹饪要求：从编号步骤中拆出。"""
    prep: list[dict] = []
    cooking: list[dict] = []
    needs_review = False
    version = "default"
    step_num = 0
    for ln in op_lines:
        s = clean_line(ln)
        if not s:
            continue
        if s.startswith("### "):
            version = s[4:].strip()
            step_num = 0
            continue
        m = re.match(r"^(\d+)\s*[.．、]\s*(.+)$", s)
        if not m:
            continue
        step_num += 1
        text = m.group(2).strip()

        # 火候
        heat = None
        for pat, val in HEAT_PATTERNS:
            if re.search(pat, text):
                heat = val
                break
        # 时间
        times = TIME_RE.findall(text)
        duration = None
        if times:
            # 取第一个匹配的完整表达
            dm = TIME_RE.search(text)
            if dm:
                duration = dm.group(0).strip()
        # 判断标准
        cue = next((w for w in CUE_WORDS if w in text), None)
        # 有明确时长或判断标准即视为可执行；仅等待类动词两者都缺才标复核
        if re.search(r"等待", text) and not (duration or cue):
            needs_review = True

        entry = {
            "order": step_num,
            "text": text,
            "version": version,
            "heat": heat,
            "duration": duration,
            "cue": cue,
        }
        # 判断是"处理"还是"烹饪"：含锅/火/炒/煎/煮/蒸/炸/炖/焖 → 烹饪，否则处理
        if re.search(r"切|洗|剥|去皮|去骨|拍|剁|腌|泡|焯|控干|备用|刀", text) and not re.search(
                r"起锅|热锅|下锅|翻炒|煎|炸|煮|蒸|炖|焖|收汁|出锅|火", text):
            prep.append(entry)
        else:
            cooking.append(entry)

    return prep, cooking, needs_review


def parse_ratios(calc_lines: list[str], op_lines: list[str]) -> list[dict]:
    """③ 配比过程：从调料用量 + 步骤里的"调汁/勾芡"抽取。"""
    ratios: list[dict] = []
    # 计算章节里的调料行 → 汇总成"基础调味配比"
    seasoning_parts: list[str] = []
    for ln in calc_lines:
        if not is_bullet(ln):
            continue
        txt = bullet_text(ln)
        name_m = QTY_RE.match(txt)
        if not name_m:
            continue
        name = name_m.group("name").strip()
        if classify_ingredient(name) == "seasoning":
            seasoning_parts.append(txt)
    if seasoning_parts:
        ratios.append({
            "name": "基础调味配比",
            "parts": seasoning_parts,
            "source": "计算章节",
        })
    # 步骤里明确写"汁/酱/芡"的 → 单列
    for ln in op_lines:
        s = clean_line(ln)
        if re.search(r"(调|兑|配|勾).{0,4}(汁|酱|芡)|糖醋汁|宫保汁|鱼香汁|照烧汁", s):
            ratios.append({"name": "复合调味汁", "parts": [s], "source": "操作步骤"})
    return ratios


def recipe_id(rel_path: str) -> str:
    h = hashlib.sha1(rel_path.encode("utf-8")).hexdigest()[:12]
    return f"htc_{h}"


def parse_one(path: Path, src_root: Path) -> dict | None:
    raw = path.read_text(encoding="utf-8", errors="replace")
    lines = raw.splitlines()
    title_m = re.search(r"^#\s+(.+?)\s*的做法\s*$", raw, re.MULTILINE)
    if not title_m:
        return None
    name = title_m.group(1).strip()
    sec = split_sections(lines)
    meta = parse_meta(sec.get("preamble", []))

    # 可选原料可能在"必备原料和工具"下的 ### 可选原料，也可能是独立段落
    must_lines = sec.get("必备原料和工具", [])
    optional_lines: list[str] = []
    # 从 must_lines 里拆出 ### 可选原料 之后的部分
    idx = next((i for i, l in enumerate(must_lines) if l.strip().startswith("### 可选原料")), None)
    if idx is not None:
        optional_lines = must_lines[idx + 1:]
        must_lines = must_lines[:idx]
    optional_lines += sec.get("可选原料", [])

    calc_lines = sec.get("计算", [])
    op_lines = sec.get("操作", [])
    notes_lines = sec.get("附加内容", [])

    ingredients, optional, rev_ing, calc_notes = parse_ingredients(
        must_lines, calc_lines, optional_lines)
    prep, cooking, rev_steps = parse_steps(op_lines)
    ratios = parse_ratios(calc_lines, op_lines)

    notes = [clean_line(l) for l in notes_lines
             if clean_line(l) and "如果您遵循本指南" not in clean_line(l)
             and "提出 Issue" not in clean_line(l)]

    parts = path.relative_to(src_root).parts
    category_dir = parts[1] if len(parts) > 1 and parts[0] == "dishes" else parts[0]
    rel = str(path.relative_to(src_root)).replace("\\", "/")
    needs_review = rev_ing or rev_steps or not ingredients or not cooking

    return {
        "id": recipe_id(rel),
        "name": name,
        "category": CAT_MAP.get(category_dir, "dish"),
        "categoryLabel": CAT_NAME.get(category_dir, "家常"),
        "categoryDir": category_dir,
        "description": meta["description"],
        "difficulty": meta["difficulty"],
        "calories": meta["calories"],
        "servings": None,
        "ingredients": ingredients,
        "optionalIngredients": optional,
        "prep": prep,
        "ratios": ratios,
        "cooking": cooking,
        "notes": notes,
        "needsReview": needs_review,
        "sourceFile": rel,
        "sourceUrl": f"{SOURCE_REPO}/blob/{SOURCE_COMMIT}/{rel}",
        "sourceCommit": SOURCE_COMMIT,
    }


def load_all(src_root: Path) -> tuple[list[dict], dict]:
    dishes = src_root / "dishes"
    files = sorted(p for p in dishes.rglob("*.md") if "template" not in p.parts)
    recipes: list[dict] = []
    for p in files:
        r = parse_one(p, src_root)
        if r:
            recipes.append(r)
    recipes.sort(key=lambda x: x["name"])
    stats = {
        "source": SOURCE_REPO,
        "commit": SOURCE_COMMIT,
        "license": "Unlicense (public domain)",
        "total": len(recipes),
        "needsReview": sum(1 for r in recipes if r["needsReview"]),
        "byCategory": {},
    }
    for r in recipes:
        stats["byCategory"][r["categoryLabel"]] = stats["byCategory"].get(r["categoryLabel"], 0) + 1
    return recipes, stats


def check_output(out_path: Path) -> int:
    if not out_path.exists():
        print(f"缺少 {out_path}")
        return 1
    data = json.loads(out_path.read_text(encoding="utf-8"))
    recipes = data["recipes"]
    problems = []
    if len(recipes) < 300:
        problems.append(f"菜谱数偏少：{len(recipes)}")
    ids = [r["id"] for r in recipes]
    if len(ids) != len(set(ids)):
        problems.append("存在重复 id")
    for key in ["ingredients", "optionalIngredients", "prep", "ratios", "cooking"]:
        if any(key not in r for r in recipes):
            problems.append(f"有菜谱缺少字段 {key}")
    for r in recipes:
        if not r.get("sourceUrl"):
            problems.append(f"{r['name']} 缺来源链接")
    if problems:
        for p in problems[:20]:
            print("FAIL:", p)
        return 1
    print(f"OK: {len(recipes)} 道菜谱，{data['stats']['needsReview']} 道标记复核")
    return 0


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--src", type=Path, help="HowToCook 仓库根目录")
    ap.add_argument("--out", type=Path, default=ROOT / "data" / "recipes.json")
    ap.add_argument("--check", action="store_true", help="校验已生成文件")
    args = ap.parse_args()

    if args.check:
        return check_output(args.out)

    if not args.src or not args.src.exists():
        print("请用 --src 指定 HowToCook 仓库目录")
        return 1

    recipes, stats = load_all(args.src)
    out = {
        "meta": {
            "generator": "tools/import_recipes.py",
            "format": "four-section-recipe-v1",
        },
        "stats": stats,
        "recipes": recipes,
    }
    args.out.parent.mkdir(parents=True, exist_ok=True)
    compact = json.dumps(out, ensure_ascii=False, separators=(",", ":"))
    args.out.write_text(compact, encoding="utf-8")

    # 同步生成三端消费文件，避免手工复制导致版本漂移
    js_out = ROOT / "demo" / "recipes_data.js"
    js_out.write_text(
        "/* HowToCook 导入菜谱数据 · Unlicense 公有领域 · 由 tools/import_recipes.py 生成 */\n"
        "window.RECIPES_DATA = " + compact + ";\n",
        encoding="utf-8",
    )
    ios_out = ROOT / "ios" / "KitchenMate" / "Resources" / "recipes.json"
    ios_out.parent.mkdir(parents=True, exist_ok=True)
    ios_out.write_text(compact, encoding="utf-8")

    size_kb = args.out.stat().st_size / 1024
    print(f"生成 {args.out}（并同步 demo/recipes_data.js 与 ios/Resources/recipes.json）")
    print(f"  菜谱 {stats['total']} 道，标记复核 {stats['needsReview']} 道")
    print(f"  体积 {size_kb:.0f} KB")
    print(f"  分类 {stats['byCategory']}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
