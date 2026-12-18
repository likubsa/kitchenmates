#!/usr/bin/env python3
"""厨伴 KitchenMate · 本机验证驱动器（跨平台）

一条命令跑完当前机器上**所有能跑的**验证项，并对 macOS 专属步骤做显式跳过说明。

    python tools/verify_all.py            # 全量（自动跳过当前平台跑不了的）
    python tools/verify_all.py --fast     # 跳过 Demo 浏览器回归（最快，约 5 秒）
    python tools/verify_all.py --macos    # 额外强制执行 macOS 专属步骤
    python tools/verify_all.py --list     # 只列出检查项

设计原则
--------
1. **不假装通过**：跑不了的检查一律标记 SKIP 并说明原因，绝不计入通过数。
2. **退出码可信**：有 FAIL → 1；全 PASS → 0；只有 SKIP → 0 但会打印提醒。
3. **零外部依赖**：只用 Python 标准库，不引入 pytest 之类的包。
"""

from __future__ import annotations

import argparse
import os
import platform
import shutil
import socket
import subprocess
import sys
import time
from dataclasses import dataclass, field
from pathlib import Path

# tools/verify_all.py → 上一级是仓库根目录
ROOT = Path(__file__).resolve().parent.parent
IOS = ROOT / "ios" / "KitchenMate"

PASS, FAIL, SKIP = "PASS", "FAIL", "SKIP"
ICON = {PASS: "✅", FAIL: "❌", SKIP: "⏭"}


@dataclass
class Result:
    name: str
    status: str
    detail: str = ""
    duration: float = 0.0
    output: str = ""


@dataclass
class Check:
    key: str
    name: str
    fn: object = None
    platforms: tuple[str, ...] = ("any",)
    needs: tuple[str, ...] = ()
    macos_only: bool = False
    note: str = ""
    results: list[Result] = field(default_factory=list)


def run(cmd: list[str], cwd: Path, timeout: int = 600,
        env: dict | None = None) -> tuple[int, str]:
    """执行子进程，返回 (退出码, 合并输出)。"""
    merged = dict(os.environ)
    if env:
        merged.update(env)
    try:
        proc = subprocess.run(
            cmd, cwd=str(cwd), capture_output=True, text=True,
            timeout=timeout, env=merged, encoding="utf-8", errors="replace",
        )
    except subprocess.TimeoutExpired:
        return 124, f"⏱ 超过 {timeout}s 未完成"
    except FileNotFoundError:
        return 127, f"找不到可执行文件：{cmd[0]}"
    return proc.returncode, (proc.stdout or "") + (proc.stderr or "")


def is_macos() -> bool:
    return platform.system() == "Darwin"


def have(tool: str) -> bool:
    return shutil.which(tool) is not None


# ---------------------------------------------------------------------------
# 检查项实现
# ---------------------------------------------------------------------------

def check_js_syntax() -> Result:
    if not have("node"):
        return Result("Demo 脚本语法", SKIP, "未安装 Node.js")
    ok = True
    msgs = []
    for f in ("demo/app.js", "demo/data.js"):
        code, out = run(["node", "--check", f], ROOT, timeout=60)
        if code != 0:
            ok = False
            msgs.append(f"{f}: {out.strip()[:200]}")
    return Result(
        "Demo 脚本语法",
        PASS if ok else FAIL,
        "app.js / data.js 语法合法" if ok else "; ".join(msgs),
    )


def check_swift_static() -> Result:
    script = IOS / "check_consistency.py"
    if not script.exists():
        return Result("Swift 静态一致性", FAIL, "缺少 check_consistency.py")
    code, out = run([sys.executable, str(script)], IOS, timeout=180)
    detail = "未发现引用/括号/关系层面的错误"
    for line in out.splitlines():
        if line.strip().startswith("扫描"):
            detail = line.strip()
    if code != 0:
        detail = out.strip()[-400:]
    return Result("Swift 静态一致性", PASS if code == 0 else FAIL, detail)


def check_pbxproj() -> Result:
    script = IOS / "tools" / "pbxproj_lint.py"
    if not script.exists():
        return Result("Xcode 工程结构", FAIL, "缺少 pbxproj_lint.py")
    code, out = run([sys.executable, str(script)], IOS, timeout=180)
    detail = "plist 合法、引用完整、源码与资源齐备"
    if code != 0:
        detail = out.strip()[-400:]
    return Result("Xcode 工程结构", PASS if code == 0 else FAIL, detail)


def check_selftest() -> Result:
    script = IOS / "tools" / "selftest_lint.py"
    if not script.exists():
        return Result("校验器反向注入自检", FAIL, "缺少 selftest_lint.py")
    code, out = run([sys.executable, str(script)], IOS, timeout=180)
    # 只统计用例行（含"已被检出"），排除末尾的总计行
    hits = sum(1 for line in out.splitlines() if "已被检出" in line)
    detail = f"反向注入 {hits}/4 全部检出（校验器确有检测能力）"
    if code != 0:
        detail = out.strip()[-400:]
    return Result("校验器反向注入自检", PASS if code == 0 else FAIL, detail)


def check_project_sync() -> Result:
    script = IOS / "tools" / "generate_xcodeproj.py"
    if not script.exists():
        return Result("工程 ↔ 源码一致性", FAIL, "缺少 generate_xcodeproj.py")
    code, out = run([sys.executable, str(script), "--check"], IOS, timeout=180)
    detail = "pbxproj 与磁盘源码同步"
    if code != 0:
        detail = out.strip()[-400:]
    return Result("工程 ↔ 源码一致性", PASS if code == 0 else FAIL, detail)


def _free_port() -> int:
    with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as s:
        s.bind(("127.0.0.1", 0))
        return s.getsockname()[1]


def check_demo_regression() -> Result:
    """真实浏览器跑一遍 Demo 七项功能。"""
    if not have("node"):
        return Result("Demo 交互回归", SKIP, "未安装 Node.js")
    if not (ROOT / "node_modules" / "playwright-core").exists():
        return Result("Demo 交互回归", SKIP,
                      "缺少 playwright-core，请先运行：npm install")

    port = _free_port()
    server = subprocess.Popen(
        [sys.executable, "-m", "http.server", str(port), "--bind", "127.0.0.1"],
        cwd=str(ROOT), stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
    )
    base = f"http://127.0.0.1:{port}/demo/index.html"
    try:
        # 等端口就绪
        for _ in range(50):
            try:
                with socket.create_connection(("127.0.0.1", port), timeout=0.5):
                    break
            except OSError:
                time.sleep(0.1)
        else:
            return Result("Demo 交互回归", FAIL, "本地静态服务器启动超时")

        code, out = run(
            ["node", "demo/tests/verify.mjs"], ROOT, timeout=600,
            env={"DEMO_BASE": base},
        )
        summary = ""
        for line in out.splitlines():
            if "通过" in line and "失败" in line:
                summary = line.strip()
                break
        if code != 0:
            return Result("Demo 交互回归", FAIL, summary or out.strip()[-400:], output=out)
        return Result("Demo 交互回归", PASS, summary or "全部断言通过", output=out)
    finally:
        server.terminate()
        try:
            server.wait(timeout=5)
        except subprocess.TimeoutExpired:
            server.kill()


def check_swift_test() -> Result:
    """swift test —— 需要 SwiftData，仅 Apple 平台可用。"""
    if not have("swift"):
        return Result("Swift 单元测试 (swift test)", SKIP,
                      "本机无 Swift 工具链（需 macOS + Xcode 15+）")
    if platform.system() != "Darwin":
        # Linux 上有 Swift 也没有 SwiftData（Apple 平台专有），
        # 强行跑必然报 "no such module 'SwiftData'"，属于误报。
        return Result("Swift 单元测试 (swift test)", SKIP,
                      f"{platform.system()} 上无 SwiftData（Apple 平台专有），"
                      "请在 macOS 上运行或用 GitHub Actions 的 macos runner")
    code, out = run(["swift", "test"], IOS, timeout=900)
    passed = ""
    for line in out.splitlines():
        if "Executed" in line and "tests" in line:
            passed = line.strip()
            break
    if code != 0:
        return Result("Swift 单元测试 (swift test)", FAIL,
                      passed or out.strip()[-600:], output=out)
    return Result("Swift 单元测试 (swift test)", PASS, passed or "全部用例通过", output=out)


def check_xcodebuild() -> Result:
    """xcodebuild 模拟器构建 —— 只有 macOS 能做。"""
    if platform.system() != "Darwin":
        return Result("iOS 模拟器构建 (xcodebuild)", SKIP,
                      f"xcodebuild 仅存在于 macOS（当前 {platform.system()}）")
    if not have("xcodebuild"):
        return Result("iOS 模拟器构建 (xcodebuild)", SKIP,
                      "本机无 Xcode（需 macOS + Xcode 15+）")
    cmd = [
        "xcodebuild", "-project", "KitchenMate.xcodeproj",
        "-scheme", "KitchenMate",
        "-destination", "generic/platform=iOS Simulator",
        # 与 SPM 的 .build 分开，避免 swift test 与 xcodebuild 争同一目录
        "-derivedDataPath", str(IOS / ".build" / "DerivedData"),
        "CODE_SIGNING_ALLOWED=NO", "build",
    ]
    code, out = run(cmd, IOS, timeout=1800)
    if code != 0:
        err = [l for l in out.splitlines() if "error:" in l][:6]
        return Result("iOS 模拟器构建 (xcodebuild)", FAIL,
                      "; ".join(err) or out.strip()[-600:], output=out)
    return Result("iOS 模拟器构建 (xcodebuild)", PASS, "编译成功", output=out)


# ---------------------------------------------------------------------------
# 检查项清单
# ---------------------------------------------------------------------------

CHECKS: list[Check] = [
    Check("js", "Demo 脚本语法", check_js_syntax),
    Check("static", "Swift 静态一致性", check_swift_static),
    Check("pbxproj", "Xcode 工程结构", check_pbxproj),
    Check("selftest", "校验器反向注入自检", check_selftest),
    Check("sync", "工程 ↔ 源码一致性", check_project_sync),
    Check("demo", "Demo 交互回归", check_demo_regression),
    Check("swifttest", "Swift 单元测试 (swift test)", check_swift_test,
          macos_only=True),
    Check("xcode", "iOS 模拟器构建 (xcodebuild)", check_xcodebuild,
          macos_only=True),
]


def main() -> int:
    ap = argparse.ArgumentParser(description="厨伴本机验证驱动器")
    ap.add_argument("--fast", action="store_true", help="跳过 Demo 浏览器回归")
    ap.add_argument("--macos", action="store_true", help="额外强制执行 macOS 专属步骤")
    ap.add_argument("--no-build", action="store_true",
                    help="跳过 xcodebuild（只跑 swift test，避免与构建 job 重复编译）")
    ap.add_argument("--list", action="store_true", help="只列出检查项")
    args = ap.parse_args()

    if args.list:
        print("检查项：")
        for c in CHECKS:
            tag = "（仅 macOS）" if c.macos_only else ""
            print(f"  - {c.name}{tag}")
        return 0

    mac = is_macos()
    print("=" * 62)
    print("  厨伴 KitchenMate · 本机验证")
    print(f"  平台：{platform.system()} {platform.release()}  |  "
          f"Python {platform.python_version()}")
    print("=" * 62)

    results: list[Result] = []
    for c in CHECKS:
        if args.fast and c.key == "demo":
            results.append(Result(c.name, SKIP, "--fast 已跳过"))
            print(f"{ICON[SKIP]} {c.name} … 已跳过")
            continue
        if args.no_build and c.key == "xcode":
            results.append(Result(c.name, SKIP, "--no-build 已跳过"))
            print(f"{ICON[SKIP]} {c.name} … 已跳过")
            continue
        if c.macos_only and not mac and not args.macos:
            reason = ("当前不是 macOS" if not args.macos else "强制执行")
            results.append(Result(c.name, SKIP, reason))
            print(f"{ICON[SKIP]} {c.name} … 跳过（{reason}）")
            continue

        print(f"· {c.name} …", end="", flush=True)
        t0 = time.time()
        try:
            r = c.fn()
        except Exception as exc:  # noqa: BLE001
            r = Result(c.name, FAIL, f"检查器自身异常：{exc}")
        r.duration = time.time() - t0
        results.append(r)
        print(f"\r{ICON[r.status]} {c.name}  ({r.duration:.1f}s)  {r.detail[:100]}")

    # ---- 汇总 ----
    print()
    print("-" * 62)
    p = sum(1 for r in results if r.status == PASS)
    f = sum(1 for r in results if r.status == FAIL)
    s = sum(1 for r in results if r.status == SKIP)
    print(f"  通过 {p} · 失败 {f} · 跳过 {s}")
    print("-" * 62)

    if f:
        print("\n失败项：")
        for r in results:
            if r.status == FAIL:
                print(f"  ❌ {r.name}")
                for line in (r.output or r.detail).splitlines()[-12:]:
                    print(f"       {line}")
        return 1

    if s:
        print("\n跳过项（说明）：")
        for r in results:
            if r.status == SKIP:
                print(f"  ⏭ {r.name} — {r.detail}")
        if not mac:
            print(
                "\n  📎 App 真实编译（swift test / xcodebuild）只能在 macOS 上完成。\n"
                "     没有 Mac？用 GitHub Actions 免费跑：见 docs/验证指南.md"
            )
    else:
        print("\n✅ 全部通过，包括 App 编译验证。")
    return 0


if __name__ == "__main__":
    sys.exit(main())
