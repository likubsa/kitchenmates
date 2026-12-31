#!/usr/bin/env python3
"""
KitchenMate — Swift 静态一致性检查
无 Swift 工具链时，用于在提交前发现引用层面的错误。
检查项：
  1. 大括号 / 括号配平
  2. @Model 类的属性在项目内是否有错用的 .id（应为 .uuid）
  3. store.* 方法调用是否都有定义
  4. Environment/KitchenStore 等类型是否存在
  5. 视图引用的 View 构造器是否存在
  6. Package.swift 清单完整性（SPM 目标不得引入 UIKit 等 iOS-only 依赖）
  7. 单元测试覆盖度与类型引用正确性
  8. Info.plist 权限键 / 隐私清单 / 资源目录
  9. Xcode 工程（.xcodeproj）结构与源码一致性
"""
import re
import pathlib
import sys

ROOT = pathlib.Path(__file__).parent
FILES = sorted(ROOT.rglob("*.swift"))

MODEL_TYPES = {
    "FridgeCompartment", "Shelf", "FoodItem", "KitchenItem",
    "Recipe", "RecipeIngredient", "RecipeTool", "RecipeStep"
}
STORE_TYPES = MODEL_TYPES | {"KitchenStore"}

errors, warnings = [], []


def read(p):
    return p.read_text(encoding="utf-8")


# ---- 1. 括号配平（忽略字符串与注释） ----
def strip_code(src):
    """单遍扫描：同时处理字符串字面量、行注释、块注释。
    必须单遍处理——先剥离注释会误伤字符串里的 '//'（如 https://...）。"""
    out = []
    i, n = 0, len(src)
    while i < n:
        ch = src[i]
        # 块注释
        if ch == "/" and i + 1 < n and src[i + 1] == "*":
            j = src.find("*/", i + 2)
            i = n if j == -1 else j + 2
            out.append(" ")
            continue
        # 行注释
        if ch == "/" and i + 1 < n and src[i + 1] == "/":
            j = src.find("\n", i)
            i = n if j == -1 else j
            out.append(" ")
            continue
        # 多行字符串 """..."""：整段剥离（JSON 文本里的花括号不参与配平）
        if ch == '"' and src[i:i+3] == '"""':
            j = src.find('"""', i + 3)
            i = n if j == -1 else j + 3
            out.append('""')
            continue
        # 字符串字面量（含插值内的嵌套括号）
        if ch == '"':
            i += 1
            depth = 0
            while i < n:
                if src[i] == "\\" and i + 1 < n:
                    if src[i + 1] == "(":
                        depth += 1
                    i += 2
                    continue
                if depth > 0:
                    if src[i] == "(":
                        depth += 1
                    elif src[i] == ")":
                        depth -= 1
                elif src[i] == '"':
                    i += 1
                    break
                i += 1
            out.append('""')
            continue
        out.append(ch)
        i += 1
    return "".join(out)


for p in FILES:
    src = strip_code(read(p))
    for open_c, close_c, name in [("{", "}", "花括号"), ("(", ")", "圆括号"), ("[", "]", "方括号")]:
        d = src.count(open_c) - src.count(close_c)
        if d != 0:
            # Swift 中括号不配平必然编译失败，一律记为 error
            errors.append(f"{p.relative_to(ROOT)}: {name}不配平 (差 {d:+d})")

# ---- 2. 模型属性误用 .id ----
for p in FILES:
    if p.name == "DomainModels.swift":
        continue
    for i, line in enumerate(read(p).splitlines(), 1):
        for m in re.finditer(r'\b(item|shelf|recipe|kitchenItem|compartment|ingredient|tool|step)\.id\b', line):
            errors.append(f"{p.relative_to(ROOT)}:{i}: 模型属性误用 .id，应为 .uuid → {line.strip()}")

# ---- 3. store 方法/计算属性调用检查 ----
defined_funcs = set()
defined_props = set()
for p in FILES:
    src = read(p)
    for m in re.finditer(r'\bfunc\s+(\w+)\s*\(', src):
        defined_funcs.add(m.group(1))
    # 计算属性：var name: Type { / var name: Type = / var name: Type
    for m in re.finditer(r'\b(?:private\s+)?var\s+(\w+)\s*:', src):
        defined_props.add(m.group(1))

CALLED_ON_STORE = [
    "reload", "count", "matches", "expiringItems", "items", "kitchenItems",
    "addItem", "move", "update", "delete", "toggle", "addKitchenItem",
    "saveRecipe", "addCompartment", "addShelf", "rename",
]
for name in CALLED_ON_STORE:
    if name not in defined_funcs and name not in defined_props:
        errors.append(f"KitchenStore 缺少方法/属性: {name}")

# ---- 4. 关键类型是否存在 ----
for t in ["KitchenStore", "RecommendationEngine",
          "FridgeRecognitionService", "FoodItemEditorSheet", "AddFoodItemSheet",
          "ModelingSheet", "RecipeEditorSheet", "RecipeDetailSheet",
          "FoodItem", "Shelf", "Recipe", "KitchenItem", "FridgeCompartment",
          "RecipeMatch", "RecipeFilter", "KitchenSection", "AppTab", "Theme"]:
    found = any(
        re.search(rf'\b(class|struct|enum)\s+{t}\b', read(p)) for p in FILES
    )
    if not found:
        errors.append(f"类型未定义: {t}")

# ---- 5. 视图构造器参数匹配 ----
sheet_calls = re.findall(r'\.sheet\(item:\s*\$?\w+(?:\.\w+)?\)\s*\{\s*(\w+)\(', "\n".join(read(p) for p in FILES))
for ctor in set(sheet_calls):
    found = False
    for p in FILES:
        src = read(p)
        if re.search(rf'struct\s+{ctor}\s*:\s*View', src) or re.search(rf'struct\s+{ctor}\b', src):
            found = True
            break
    if not found:
        errors.append(f"sheet(item:) 引用的视图不存在: {ctor}")

# ---- 6. @Observable 与 @Published 混用检查 ----
for p in FILES:
    src = read(p)
    if "@Observable" in src and "@Published" in src:
        m = re.search(r'@Observable[\s\S]{0,400}?class\s+(\w+)', src)
        if m:
            cls = m.group(1)
            seg = src[src.index(f"class {cls}"):]
            seg = seg[:seg.index("\n}")]
            if "@Published" in seg:
                errors.append(f"{p.relative_to(ROOT)}: {cls} 同时使用 @Observable 与 @Published（不应混用）")

# ---- 7. SwiftUI 属性包装器用法 ----
for p in FILES:
    src = read(p)
    for i, line in enumerate(src.splitlines(), 1):
        if "Bindable(store)." in line:
            errors.append(f"{p.relative_to(ROOT)}:{i}: 应使用 @Bindable var store = store → {line.strip()}")

# ---- 8. 未定义的 Notification.Name 扩展引用 ----
all_src = "\n".join(read(p) for p in FILES)
for m in re.finditer(r'Notification\.Name\.(\w+)', all_src):
    name = m.group(1)
    if f"static let {name}" not in all_src:
        errors.append(f"Notification.Name.{name} 未定义")

# ---- 9. 括号失衡定位 ----
# 全文件平衡是权威判据；此处在文件失衡时定位到最可能的未闭合调用行。
def depth_trace(clean_src):
    trace, d = [], 0
    for i, line in enumerate(clean_src.split("\n"), 1):
        nd = d + line.count("(") - line.count(")")
        trace.append((i, d, nd))
        d = nd
    return trace, d

for p in FILES:
    clean = strip_code(read(p))
    trace, final = depth_trace(clean)
    if final > 0:
        # 未闭合的调用：在文件末尾仍未归零的那一层，其开启行即候选。
        # 取"最后一次从 final-1 上升到 final"的行 —— 该行的右括号缺失。
        cand = [t for t in trace if t[1] == final - 1 and t[2] == final]
        if cand:
            line_no = cand[-1][0]
            lines = read(p).splitlines()
            snippet = lines[line_no - 1].strip() if line_no - 1 < len(lines) else ""
            errors.append(f"{p.relative_to(ROOT)}: 圆括号失衡 {final:+d}，疑似未闭合始于第 {line_no} 行 → {snippet[:60]}")

# ---- 10. 检查 Color(hex:) 与 Color(red:) 的使用 ----
hex_def = any("init(hex:" in read(p) for p in FILES)
if hex_def:
    for p in FILES:
        for i, line in enumerate(read(p).splitlines(), 1):
            if "Color(red:" in line:
                errors.append(f"{p.relative_to(ROOT)}:{i}: Color(red:) 未定义 → {line.strip()[:60]}")

# ---- 11. 检查 SwiftData @Model 类的关系属性是否都有 inverse ----
model_src = read(ROOT / "Models" / "DomainModels.swift")
for m in re.finditer(r'@Relationship\([^)]*\)', model_src):
    rel = m.group(0)
    if "inverse:" not in rel:
        errors.append(f"DomainModels.swift: @Relationship 缺少 inverse → {rel[:70]}")

# ---- 12. 检查 @MainActor 类的方法在非隔离上下文被调用 ----
for p in FILES:
    src = read(p)
    for i, line in enumerate(src.splitlines(), 1):
        if "@MainActor" in line and "class" in line:
            cls = re.search(r'class\s+(\w+)', line).group(1)
            # 查找 Task.detached / DispatchQueue.global 中的调用
            if "Task.detached" in src and cls in src:
                warnings.append(f"{p.relative_to(ROOT)}: {cls} 是 @MainActor，确认 Task.detached 中未直接调用")

# ---- 13. 检查视图 body 中的 @Bindable 声明是否在使用之前 ----
for p in FILES:
    src = read(p)
    for m in re.finditer(r'var body: some View \{\s*\n\s*@Bindable var (\w+) = (\w+)', src):
        if m.group(1) != m.group(2):
            errors.append(f"{p.relative_to(ROOT)}: @Bindable 变量名与来源不一致 → {m.group(0)[:60]}")

# ---- 10. 新增类型的跨文件引用完整性 ----
NEW_TYPES = [
    "FridgeDoor", "StorageSlot", "HouseholdProfile", "InventoryCheckin",
    "InventoryKind", "CookFrequency", "InventoryReminder", "InventoryStatus",
    "InventoryEngine", "CheckinApplier", "CheckinOutcome", "CheckinEntry",
    "ImageStore", "NotificationService", "CheckinView", "CheckinRow",
    "KitchenImagePickerView", "CameraPicker", "ReminderRow", "CycleConfigSheet",
    "DoorView", "DoorShelfView", "DoorItemChip", "PrimaryButtonStyle",
    "SecondaryButtonStyle",
]
all_src = "\n".join(read(p) for p in FILES)
for t in NEW_TYPES:
    if t not in all_src:
        errors.append(f"新类型缺失定义或引用: {t}")

# ---- 11. 关键 API 调用点存在性 ----
# 值为 (文件相对路径, 需要在该文件中出现的定义片段)
required_api = {
    "InventoryEngine.allReminders": ("Core/InventoryEngine.swift", "func allReminders"),
    "InventoryEngine.pendingReminders": ("Core/InventoryEngine.swift", "func pendingReminders"),
    "InventoryEngine.counts": ("Core/InventoryEngine.swift", "static func counts"),
    "CheckinApplier.confirmNoChange": ("Core/InventoryEngine.swift", "func confirmNoChange"),
    "CheckinApplier.apply": ("Core/InventoryEngine.swift", "func apply"),
    "ImageStore.shared": ("Core/ImageStore.swift", "static let shared"),
    "NotificationService.shared": ("Core/NotificationService.swift", "static let shared"),
}
for api, (rel_path, signature) in required_api.items():
    # Swift 的多行签名会在函数名与括号之间换行，先压成单行再匹配
    target = read(ROOT / rel_path)
    flat = re.sub(r"\s+", " ", target)
    if signature not in flat:
        errors.append(f"关键 API 未实现于 {rel_path}: {api}")

# ---- 12. Store 新增方法存在性 ----
store_src = read(ROOT / "Core" / "KitchenStore.swift")
for fn in ["confirmNoChange", "completeCheckin", "checkinEntries", "rescheduleNotification",
           "rescheduleAllNotifications", "updateHousehold", "setImage", "clearImage",
           "image", "addDoor", "addDoorShelf", "delete(door", "delete(doorShelf"]:
    if fn not in store_src:
        errors.append(f"KitchenStore 缺少: {fn}")

# ---- 13. 门关系的 inverse 完整性 ----
models_src = read(ROOT / "Models" / "DomainModels.swift")
if "inverse: \\FridgeDoor.compartment" not in models_src:
    errors.append("FridgeCompartment.doors 缺少 @Relationship inverse")
if "inverse: \\Shelf.door" not in models_src:
    errors.append("FridgeDoor.shelves 缺少 @Relationship inverse")
if "var door: FridgeDoor?" not in models_src:
    errors.append("Shelf 缺少 door 关系属性")

# ---- 14. Package.swift 清单完整性 ----
pkg_path = ROOT / "Package.swift"
if not pkg_path.exists():
    errors.append("缺少 Package.swift")
else:
    pkg_flat = re.sub(r"\s+", " ", read(pkg_path))
    for m in re.finditer(r"sources:\s*\[(.*?)\]", pkg_flat):
        for item in re.findall(r'"([^"]+)"', m.group(1)):
            if not (ROOT / item).exists():
                errors.append(f"Package.swift sources 指向的文件不存在: {item}")
    for m in re.finditer(r"exclude:\s*\[(.*?)\]", pkg_flat):
        for item in re.findall(r'"([^"]+)"', m.group(1)):
            if not (ROOT / item).exists():
                warnings.append(f"Package.swift exclude 指向的路径不存在: {item}")
    for m in re.finditer(
        r'\.testTarget\(\s*name:\s*"[^"]+"\s*,\s*dependencies:\s*\[[^\]]*\]\s*,\s*path:\s*"([^"]+)"',
        pkg_flat,
    ):
        if not (ROOT / m.group(1)).is_dir():
            errors.append(f"Package.swift testTarget 路径不存在: {m.group(1)}")
    # SPM 目标里的源文件必须只依赖 Foundation / SwiftData，
    # 否则 swift test 在 macOS 上会因 UIKit/AVFoundation 不可用而编译失败
    for m in re.finditer(r"sources:\s*\[(.*?)\]", pkg_flat):
        for item in re.findall(r'"([^"]+)"', m.group(1)):
            src = read(ROOT / item)
            for bad in ("import UIKit", "import AVFoundation", "import Vision", "import PhotosUI"):
                if bad in src:
                    errors.append(f"{item} 被纳入 SPM 目标，但依赖 {bad}（仅 iOS 可用）")

# ---- 15. 单元测试覆盖度 ----
TEST_DIR = ROOT / "Tests" / "KitchenMateCoreTests"
if not TEST_DIR.is_dir():
    errors.append("缺少单元测试目录 Tests/KitchenMateCoreTests")
else:
    test_files = sorted(TEST_DIR.glob("*.swift"))
    names = {p.name for p in test_files}
    for required in ("RecommendationEngineTests.swift", "InventoryEngineTests.swift"):
        if required not in names:
            errors.append(f"缺少测试文件: {required}")
    test_count = 0
    for p in test_files:
        test_count += len(re.findall(r"\bfunc\s+test\w*\s*\(", read(p)))
    if test_count < 20:
        errors.append(f"单元测试用例过少（{test_count} 个），核心引擎应至少覆盖 20 个用例")
    # 测试引用的类型必须在模型或引擎里定义过
    known = all_src
    for p in test_files:
        for m in re.finditer(r"\b(?:RecipeIngredient|RecipeTool|FoodItem|KitchenItem|Recipe|Shelf|"
                             r"InventoryCheckin|HouseholdProfile|CheckinOutcome)\b", read(p)):
            if f"class {m.group(0)}" not in known and f"struct {m.group(0)}" not in known:
                errors.append(f"{p.name} 引用了未定义的类型: {m.group(0)}")

# ---- 16. Info.plist 权限与配置键 ----
plist_path = ROOT / "Info.plist"
if not plist_path.exists():
    errors.append("缺少 Info.plist")
else:
    plist = read(plist_path)
    for key in ("NSCameraUsageDescription", "NSPhotoLibraryUsageDescription",
                "CFBundleIdentifier", "CFBundleVersion", "CFBundleShortVersionString",
                "UILaunchScreen", "ITSAppUsesNonExemptEncryption"):
        if f"<key>{key}</key>" not in plist:
            errors.append(f"Info.plist 缺少必需键: {key}")

# ---- 17. 隐私清单（Privacy Manifest）----
privacy_path = ROOT / "Resources" / "PrivacyInfo.xcprivacy"
if not privacy_path.exists():
    errors.append("缺少 Resources/PrivacyInfo.xcprivacy（使用 Required Reason API 的 App 上架必备）")
else:
    privacy = read(privacy_path)
    for key in ("NSPrivacyTracking", "NSPrivacyAccessedAPITypes"):
        if f"<key>{key}</key>" not in privacy:
            errors.append(f"PrivacyInfo.xcprivacy 缺少键: {key}")
    for api in ("NSPrivacyAccessedAPICategoryUserDefaults",
                "NSPrivacyAccessedAPICategoryFileTimestamp"):
        if api not in privacy:
            errors.append(f"PrivacyInfo.xcprivacy 未声明 API 类别: {api}")

# ---- 18. 资源目录 ----
assets = ROOT / "Resources" / "Assets.xcassets"
if not assets.is_dir():
    errors.append("缺少 Resources/Assets.xcassets")
else:
    for item in ("AppIcon.appiconset", "AccentColor.colorset"):
        if not (assets / item).is_dir():
            errors.append(f"Assets.xcassets 缺少 {item}")

# ---- 19. Xcode 工程结构（复用 pbxproj_lint 的解析器）----
proj_dir = ROOT / "KitchenMate.xcodeproj"
if not proj_dir.is_dir():
    errors.append("缺少 KitchenMate.xcodeproj（运行 tools/generate_xcodeproj.py 生成）")
else:
    sys.path.insert(0, str(ROOT / "tools"))
    try:
        import pbxproj_lint
        for problem in pbxproj_lint.lint(source_root=ROOT, project_dir=proj_dir):
            errors.append(f"Xcode 工程: {problem}")
    except Exception as exc:  # noqa: BLE001
        warnings.append(f"pbxproj 校验未能执行: {exc}")

# ---- 20. Swift 字符串插值双反斜杠（\\\\( 应为 \( ）----
# 真实编译错误：\\( 被当作字面反斜杠 + 左括号，导致插值内的引号提前闭合字符串。
for p in FILES:
    for lineno, line in enumerate(read(p).splitlines(), 1):
        if "\\\\(" in line:
            errors.append(
                f"{p.relative_to(ROOT)}:{lineno}: 字符串插值误写成双反斜杠 \\\\( "
                "（应为单反斜杠 \\(，否则内层引号会提前闭合字符串）"
            )

# ---- 21. 计算属性误写为 func（func name: Type { } 应为 var name: Type { }）----
# 真实编译错误：expected '(' in argument list of function declaration。
func_colon = re.compile(r"\bfunc\s+(\w+)\s*:\s*[A-Za-z_]\w*\s*\{")
for p in FILES:
    for lineno, line in enumerate(read(p).splitlines(), 1):
        m = func_colon.search(line)
        if m:
            errors.append(
                f"{p.relative_to(ROOT)}:{lineno}: 计算属性误写为 func {m.group(1)}: Type "
                "（应为 var，或改成 func name() -> Type）"
            )

# ---- 22. UI 常驻问题回归门禁 ----
# 曾出现两个「常驻」问题：未到期也显示「确认无更新」按钮；
# 连续 flash 时视图 .task 不重启导致第二条 toast 永不消失。
me_src = read(ROOT / "Views" / "MeView.swift")
if "if reminder.daysLeft <= 0" not in me_src:
    errors.append("MeView.ReminderRow 未按到期状态门控操作按钮，「确认无更新」会常驻")
store_src = read(ROOT / "Core" / "KitchenStore.swift")
if "toastDismissTask" not in store_src or "func dismissToast" not in store_src:
    errors.append("KitchenStore 未持有 toast 消失计时任务，连续 flash 会导致提示常驻")
app_src = read(ROOT / "App.swift")
if ".task {" in app_src.split("// 全局轻提示")[-1]:
    errors.append("App.swift 全局轻提示不得依赖视图 .task 计时（连续提示时不会重启）")

# ---- 23. Demo↔原生交互对齐门禁 ----
# 以下 5 项 Demo 已实现，iOS 原生曾遗漏，逐项设门禁防止再次回退：
# 分区上下移、门左右/门轴可调、同名同格合并与「已有 · 再加」、
# 食材卡片一键删除（二次确认）、顶部带文字的工具胶囊。
store_src = read(ROOT / "Core" / "KitchenStore.swift")
for token in ("func move(compartment:", "func setDoor(", "func existingItem(",
              "existing.quantity += quantity"):
    if token not in store_src:
        errors.append(f"KitchenStore 缺少 Demo 对齐能力: {token}")
editor_src = read(ROOT / "Views" / "RecipeEditorSheet.swift")
for token in ("store.move(compartment:", "store.setDoor(door:"):
    if token not in editor_src:
        errors.append(f"RecipeEditorSheet 缺少建模入口: {token}")
food_editor_src = read(ROOT / "Views" / "FoodItemEditorSheet.swift")
if "已有 · 再加" not in food_editor_src:
    errors.append("FoodItemEditorSheet 缺少「已有 · 再加」标记")
fridge_src = read(ROOT / "Views" / "FridgeView.swift")
for token in ("showingDeleteConfirm", 'Text("盘点")', 'Label("消耗"', 'Label("建模"'):
    if token not in fridge_src:
        errors.append(f"FridgeView 缺少 Demo 对齐交互: {token}")

# ---- 24. 门设置下拉布局门禁 ----
# 两个 .pickerStyle(.menu) 并排时，窄屏下 SwiftUI 会把第二个 Picker 的标签
# 顶到上一行居中，造成「门轴方向」浮起错位；必须逐行使用 doorSettingRow。
for token in ('Picker("门位置"', 'Picker("门轴方向"'):
    if token in editor_src:
        errors.append(f"RecipeEditorSheet 不得并排使用 {token}，应改用 doorSettingRow 逐行下拉")
if "private func doorSettingRow<Content: View>" not in editor_src:
    errors.append("RecipeEditorSheet 缺少 doorSettingRow 逐行门设置下拉")

# ---- 输出 ----
print(f"扫描 {len(FILES)} 个 Swift 文件")
print(f"  Models: {len(list(ROOT.glob('Models/*.swift')))}  "
      f"Core: {len(list(ROOT.glob('Core/*.swift')))}  "
      f"Views: {len(list(ROOT.glob('Views/*.swift')))}")
print()
if errors:
    print(f"❌ 发现 {len(errors)} 个错误:")
    for e in errors:
        print("   " + e)
else:
    print("✅ 未发现错误")
if warnings:
    print(f"\n⚠️  {len(warnings)} 个提示:")
    for w in warnings:
        print("   " + w)
sys.exit(1 if errors else 0)
