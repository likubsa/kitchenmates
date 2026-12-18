#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""pbxproj 结构校验器（不依赖 Xcode）。

背景
----
本机没有 macOS / Xcode，无法真正「打开工程」来验证。因此这里实现了一个
**OpenStep plist 解析器**（pbxproj 就是这种格式），把工程文件解析成
Python 的 dict / list / str 结构，再按 Xcode 的语义做结构级校验。

比字符串匹配强在哪：
- 能确认 plist 语法本身合法（括号、分号、引号配平）
- 能确认每个 24 位对象 ID 都有对应定义、每个引用都能解析
- 能确认 target → buildConfigurationList → buildConfigurations 的链路完整
- 能确认 Sources / Resources 阶段里确实包含全部源码与资源文件
- 能确认 INFOPLIST_FILE 指向的文件真实存在

用法：
    python tools/pbxproj_lint.py
"""

from __future__ import annotations

import re
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PROJECT_DIR = ROOT / "KitchenMate.xcodeproj"
PBXPROJ = PROJECT_DIR / "project.pbxproj"
SCHEME = PROJECT_DIR / "xcshareddata" / "xcschemes" / "KitchenMate.xcscheme"

ID_RE = re.compile(r"^[0-9A-F]{24}$")


# --------------------------------------------------------------------------
# OpenStep plist 解析器
# --------------------------------------------------------------------------


class ParseError(Exception):
    pass


class Parser:
    """OpenStep plist 解析器，支持 pbxproj 用到的全部语法子集。

    支持：字典 {k = v;}、数组 (a, b,)、带引号字符串、转义字符串、裸字符串、
    行注释 // 与块注释 /* */。
    """

    def __init__(self, text: str) -> None:
        self.text = text
        self.pos = 0
        self.n = len(text)

    # ---- 低层工具 ----

    def error(self, message: str) -> ParseError:
        line = self.text.count("\n", 0, self.pos) + 1
        return ParseError(f"{message}（第 {line} 行，偏移 {self.pos}）")

    def skip_ws(self) -> None:
        while self.pos < self.n:
            ch = self.text[self.pos]
            if ch in " \t\r\n":
                self.pos += 1
            elif self.text.startswith("//", self.pos):
                end = self.text.find("\n", self.pos)
                self.pos = self.n if end == -1 else end + 1
            elif self.text.startswith("/*", self.pos):
                end = self.text.find("*/", self.pos + 2)
                if end == -1:
                    raise self.error("块注释未闭合")
                self.pos = end + 2
            else:
                return

    def expect(self, ch: str) -> None:
        self.skip_ws()
        if self.pos >= self.n or self.text[self.pos] != ch:
            got = self.text[self.pos] if self.pos < self.n else "<EOF>"
            raise self.error(f"期望 '{ch}'，实际得到 '{got}'")
        self.pos += 1

    # ---- 值解析 ----

    def parse_value(self):
        self.skip_ws()
        if self.pos >= self.n:
            raise self.error("值缺失")
        ch = self.text[self.pos]
        if ch == "{":
            return self.parse_dict()
        if ch == "(":
            return self.parse_array()
        if ch == '"':
            return self.parse_quoted()
        return self.parse_bare()

    def parse_dict(self) -> dict:
        self.expect("{")
        result: dict[str, object] = {}
        while True:
            self.skip_ws()
            if self.pos < self.n and self.text[self.pos] == "}":
                self.pos += 1
                return result
            key = self.parse_value()
            if not isinstance(key, str):
                raise self.error(f"字典键必须是字符串，得到 {type(key).__name__}")
            self.skip_ws()
            if self.pos >= self.n or self.text[self.pos] != "=":
                raise self.error(f"键 '{key}' 后缺少 '='")
            self.pos += 1
            value = self.parse_value()
            self.skip_ws()
            if self.pos < self.n and self.text[self.pos] == ";":
                self.pos += 1
            result[key] = value
            if self.pos >= self.n:
                raise self.error("字典未闭合")

    def parse_array(self) -> list:
        self.expect("(")
        result: list = []
        while True:
            self.skip_ws()
            if self.pos >= self.n:
                raise self.error("数组未闭合")
            if self.text[self.pos] == ")":
                self.pos += 1
                return result
            result.append(self.parse_value())
            self.skip_ws()
            if self.pos < self.n and self.text[self.pos] == ",":
                self.pos += 1

    def parse_quoted(self) -> str:
        self.expect('"')
        out: list[str] = []
        while True:
            if self.pos >= self.n:
                raise self.error("字符串未闭合")
            ch = self.text[self.pos]
            if ch == "\\":
                self.pos += 1
                if self.pos >= self.n:
                    raise self.error("转义符后内容缺失")
                esc = self.text[self.pos]
                out.append({"n": "\n", "t": "\t", '"': '"', "\\": "\\"}.get(esc, esc))
                self.pos += 1
            elif ch == '"':
                self.pos += 1
                return "".join(out)
            else:
                out.append(ch)
                self.pos += 1

    def parse_bare(self) -> str:
        start = self.pos
        while self.pos < self.n and self.text[self.pos] not in " \t\r\n=;,(){}":
            self.pos += 1
        if start == self.pos:
            raise self.error(f"无法解析的字符 '{self.text[self.pos]}'")
        return self.text[start:self.pos]


def parse_plist(text: str) -> dict:
    parser = Parser(text)
    value = parser.parse_value()
    parser.skip_ws()
    if parser.pos != parser.n:
        raise ParseError(f"文件末尾存在多余内容（偏移 {parser.pos}）")
    if not isinstance(value, dict):
        raise ParseError("根节点必须是字典")
    return value


# --------------------------------------------------------------------------
# 结构校验
# --------------------------------------------------------------------------


def collect_ids(value, acc: set[str]) -> None:
    """递归收集所有形似对象 ID 的字符串。"""
    if isinstance(value, str):
        if ID_RE.match(value):
            acc.add(value)
    elif isinstance(value, list):
        for item in value:
            collect_ids(item, acc)
    elif isinstance(value, dict):
        for key, item in value.items():
            if ID_RE.match(key):
                acc.add(key)
            collect_ids(item, acc)


def lint(source_root: Path | None = None, project_dir: Path | None = None) -> list[str]:
    """校验工程结构。

    参数
    ----
    source_root : 源码根目录（用于与磁盘上的文件比对）。默认取本文件上级目录。
    project_dir : .xcodeproj 所在目录。默认 ``source_root/KitchenMate.xcodeproj``。

    两者分离是必要的：反向注入测试会在临时目录里放一份工程副本，
    但源码仍在真实目录，若不分离会把「副本里没有源码」误判成「源码缺失」。
    """
    source_root = source_root or ROOT
    project_dir = project_dir or (source_root / "KitchenMate.xcodeproj")
    pbxproj = project_dir / "project.pbxproj"
    scheme = project_dir / "xcshareddata" / "xcschemes" / "KitchenMate.xcscheme"

    problems: list[str] = []

    if not pbxproj.exists():
        return [f"缺少 {pbxproj}"]

    try:
        root = parse_plist(pbxproj.read_text(encoding="utf-8"))
    except ParseError as exc:
        return [f"plist 解析失败：{exc}"]

    objects = root.get("objects")
    if not isinstance(objects, dict):
        return ["缺少 objects 字典"]

    # 1. 每个对象都必须有 isa
    for oid, obj in objects.items():
        if not isinstance(obj, dict):
            problems.append(f"对象 {oid} 不是字典")
        elif "isa" not in obj:
            problems.append(f"对象 {oid} 缺少 isa")

    # 2. 所有被引用的 ID 都必须存在
    referenced: set[str] = set()
    collect_ids(objects, referenced)
    for oid in sorted(referenced):
        if oid not in objects:
            problems.append(f"引用了不存在的对象 {oid}")

    # 3. rootObject 链路
    root_oid = root.get("rootObject")
    if not isinstance(root_oid, str) or root_oid not in objects:
        problems.append("rootObject 无效")
        return problems

    project = objects[root_oid]
    if project.get("isa") != "PBXProject":
        problems.append("rootObject 不是 PBXProject")

    targets = project.get("targets", [])
    if not targets:
        problems.append("工程没有任何 target")

    # project 级构建设置：target 未设置时继承
    project_settings: dict[str, dict] = {}
    project_config_list = objects.get(project.get("buildConfigurationList", ""), {})
    for cid in project_config_list.get("buildConfigurations", []):
        config = objects.get(cid, {})
        project_settings[config.get("name", "")] = config.get("buildSettings", {})

    app_targets = []
    for tid in targets:
        target = objects.get(tid, {})
        if target.get("isa") == "PBXNativeTarget":
            app_targets.append((tid, target))
        if target.get("productType") != "com.apple.product-type.application":
            problems.append(f"target {target.get('name')} 的 productType 不是 application")

    if not app_targets:
        problems.append("缺少 App target")
        return problems

    for tid, target in app_targets:
        name = target.get("name", "?")

        # 3.1 构建阶段
        phases = [objects.get(p, {}) for p in target.get("buildPhases", [])]
        sources = [p for p in phases if p.get("isa") == "PBXSourcesBuildPhase"]
        resources = [p for p in phases if p.get("isa") == "PBXResourcesBuildPhase"]
        if not sources:
            problems.append(f"target {name} 缺少 Sources 编译阶段")
        if not resources:
            problems.append(f"target {name} 缺少 Resources 编译阶段")

        # 3.2 全部 Swift 源文件都必须在 Sources 阶段
        compiled: set[str] = set()
        for phase in sources:
            for bf_id in phase.get("files", []):
                bf = objects.get(bf_id, {})
                ref = objects.get(bf.get("fileRef", ""), {})
                path = ref.get("path", "")
                if path.endswith(".swift"):
                    compiled.add(path)
        # Package.swift 是 SPM 清单，不属于 App target，故不计入
        on_disk = {
            p.name
            for p in list(source_root.glob("*.swift"))
            + list(source_root.glob("Models/*.swift"))
            + list(source_root.glob("Core/*.swift"))
            + list(source_root.glob("Views/*.swift"))
            if p.name != "Package.swift"
        }
        missing = on_disk - compiled
        if missing:
            problems.append(f"以下源文件未纳入编译：{sorted(missing)}")
        extra = compiled - on_disk
        if extra:
            problems.append(f"工程引用了磁盘上不存在的源文件：{sorted(extra)}")

        # 3.3 资源配置
        resource_paths = set()
        for phase in resources:
            for bf_id in phase.get("files", []):
                bf = objects.get(bf_id, {})
                ref = objects.get(bf.get("fileRef", ""), {})
                resource_paths.add(ref.get("path", ""))
        for required in ("Assets.xcassets", "PrivacyInfo.xcprivacy"):
            if required not in resource_paths:
                problems.append(f"Resources 阶段缺少 {required}")

        # 3.4 构建配置链路
        config_list = objects.get(target.get("buildConfigurationList", ""), {})
        if config_list.get("isa") != "XCConfigurationList":
            problems.append(f"target {name} 缺少有效的 buildConfigurationList")
            continue
        names = set()
        for cid in config_list.get("buildConfigurations", []):
            config = objects.get(cid, {})
            if config.get("isa") != "XCBuildConfiguration":
                problems.append(f"target {name} 的构建配置类型异常")
                continue
            config_name = config.get("name", "")
            names.add(config_name)
            # 有效设置 = project 级 + target 级（target 覆盖 project）
            settings = dict(project_settings.get(config_name, {}))
            settings.update(config.get("buildSettings", {}))
            if config_name == "Debug":
                if settings.get("GENERATE_INFOPLIST_FILE") != "NO":
                    problems.append("GENERATE_INFOPLIST_FILE 应为 NO（工程自带 Info.plist）")
                if settings.get("SWIFT_VERSION") is None:
                    problems.append("缺少 SWIFT_VERSION")
                if settings.get("IPHONEOS_DEPLOYMENT_TARGET") is None:
                    problems.append("缺少 IPHONEOS_DEPLOYMENT_TARGET")
            if config_name == "Release" and settings.get("SWIFT_VERSION") is None:
                problems.append("Release 缺少 SWIFT_VERSION")
        for required in ("Debug", "Release"):
            if required not in names:
                problems.append(f"target {name} 缺少 {required} 构建配置")

        # 3.5 Info.plist 必须真实存在
        for cid in config_list.get("buildConfigurations", []):
            settings = objects.get(cid, {}).get("buildSettings", {})
            plist_path = settings.get("INFOPLIST_FILE")
            if isinstance(plist_path, str) and plist_path:
                if not (source_root / plist_path).exists():
                    problems.append(f"INFOPLIST_FILE 指向的文件不存在：{plist_path}")

        # 3.6 产品引用
        product = objects.get(target.get("productReference", ""), {})
        if product.get("isa") != "PBXFileReference":
            problems.append(f"target {name} 的 productReference 无效")

    # 4. scheme 必须可解析，且指向真实存在的 target
    if not scheme.exists():
        problems.append("缺少共享 scheme")
    else:
        try:
            tree = ET.parse(scheme)
        except ET.ParseError as exc:
            problems.append(f"scheme XML 解析失败：{exc}")
        else:
            refs = tree.getroot().iter("BuildableReference")
            blueprint_ids = {r.get("BlueprintIdentifier") for r in refs}
            target_ids = {tid for tid, _ in app_targets}
            if not (blueprint_ids & target_ids):
                problems.append("scheme 的 BlueprintIdentifier 未指向任何 App target")
            for r in refs:
                container = r.get("ReferencedContainer", "")
                if not container.endswith(".xcodeproj"):
                    problems.append("scheme 的 ReferencedContainer 异常")

    return problems


def main() -> int:
    problems = lint()
    if problems:
        print("❌ pbxproj 结构校验未通过：")
        for p in problems:
            print(f"  - {p}")
        return 1
    print("✅ pbxproj 结构校验通过（plist 合法、引用完整、源码与资源齐备）")
    return 0


if __name__ == "__main__":
    sys.exit(main())
