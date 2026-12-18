#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""校验器反向注入验证（证明检查器不是「永远通过」）。

做法：把工程复制到临时目录，分别注入 3 类典型错误，确认 lint 能各自报出来。
任何一项没被检出，本脚本即判定失败 —— 这样才能信任 CI 里的校验结论。

用法：
    python tools/selftest_lint.py
"""

from __future__ import annotations

import re
import shutil
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import pbxproj_lint  # noqa: E402


def run_case(name: str, mutate, expect_substring: str) -> bool:
    """在临时副本上注入错误并验证能被检出。"""
    tmp = Path(tempfile.mkdtemp(prefix="pbxproj-selftest-"))
    try:
        src_root = pbxproj_lint.ROOT
        proj_src = src_root / "KitchenMate.xcodeproj"
        proj_dst = tmp / "KitchenMate.xcodeproj"
        shutil.copytree(proj_src, proj_dst)

        text = (proj_dst / "project.pbxproj").read_text(encoding="utf-8")
        broken = mutate(text)
        (proj_dst / "project.pbxproj").write_text(broken, encoding="utf-8")

        # 源码仍在真实目录，只把工程副本换成临时的
        problems = pbxproj_lint.lint(source_root=src_root, project_dir=proj_dst)

        hit = any(expect_substring in p for p in problems)
        if hit:
            print(f"✅ {name}：已被检出")
            return True
        print(f"❌ {name}：未被检出！实际问题列表 = {problems}")
        return False
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


def drop_source_entry(text: str) -> str:
    """把 Sources 阶段中的一个 Swift 文件摘掉。"""
    match = re.search(r"\n\t\t\t\t([0-9A-F]{24}) /\* (\S+\.swift) in Sources \*/,", text)
    if not match:
        raise AssertionError("没找到可摘掉的 Swift 条目")
    return text.replace(match.group(0), "\n")


def break_reference(text: str) -> str:
    """把某个 fileRef 指向一个不存在的对象 ID。"""
    return re.sub(
        r"fileRef = [0-9A-F]{24}",
        "fileRef = DEADBEEFDEADBEEFDEADBEEF",
        text,
        count=1,
    )


def break_syntax(text: str) -> str:
    """破坏 plist 语法（根字典后多出一个右花括号）。"""
    return text.replace("rootObject = ", "} rootObject = ", 1)


def break_scheme(text: str) -> str:
    """让 scheme 指向不存在的 BlueprintIdentifier。"""
    return re.sub(
        r'BlueprintIdentifier = "[0-9A-F]{24}"',
        'BlueprintIdentifier = "000000000000000000000000"',
        text,
    )


def main() -> int:
    cases = [
        ("Sources 阶段丢失源文件", drop_source_entry, "未纳入编译"),
        ("引用了不存在的对象 ID", break_reference, "引用了不存在的对象"),
        ("plist 语法被破坏", break_syntax, "解析失败"),
    ]

    results = []
    for name, mutate, expect in cases:
        results.append(run_case(name, mutate, expect))

    # scheme 单独校验
    tmp = Path(tempfile.mkdtemp(prefix="pbxproj-selftest-scheme-"))
    try:
        src_root = pbxproj_lint.ROOT
        proj_src = src_root / "KitchenMate.xcodeproj"
        proj_dst = tmp / "KitchenMate.xcodeproj"
        shutil.copytree(proj_src, proj_dst)
        scheme = proj_dst / "xcshareddata" / "xcschemes" / "KitchenMate.xcscheme"
        scheme.write_text(break_scheme(scheme.read_text(encoding="utf-8")), encoding="utf-8")

        problems = pbxproj_lint.lint(source_root=src_root, project_dir=proj_dst)
        if any("BlueprintIdentifier" in p for p in problems):
            print("✅ scheme 指向无效 target：已被检出")
            results.append(True)
        else:
            print(f"❌ scheme 指向无效 target：未被检出！{problems}")
            results.append(False)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)

    if all(results):
        print("\n✅ 反向注入验证全部通过：校验器确实具备检测能力")
        return 0
    print("\n❌ 反向注入验证存在漏检")
    return 1


if __name__ == "__main__":
    sys.exit(main())
