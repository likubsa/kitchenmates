#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""生成 KitchenMate.xcodeproj（工程文件）。

为什么可以脚本生成
------------------
`.xcodeproj/project.pbxproj` **不是二进制**，而是 OpenStep 结构的 plist 文本。
Xcode 对它的语法要求稳定，因此可以用脚本生成。写成生成器而不是手搓一次性的
工程文件，好处是：源码增删文件后重新跑一次脚本，工程与代码永远同步，
不会出现「Xcode 里文件是红的、文件在磁盘上却存在」的经典脱节问题。

生成内容
--------
- ``project.pbxproj``            主工程文件（1 个 App target）
- ``project.xcworkspace/``       工作区数据
- ``xcshareddata/xcschemes/``    共享 scheme（保证 `xcodebuild -scheme KitchenMate` 可用）

用法
----
    python tools/generate_xcodeproj.py          # 生成
    python tools/generate_xcodeproj.py --check  # 只校验工程与源码是否一致（CI 用）

环境说明
--------
本机为 Windows、无 Xcode，因此**无法在此验证**工程能否被 Xcode 正常打开。
已做的校验：plist 结构自洽（所有引用的 UUID 都有定义）、全部 Swift 源文件均被纳入
Sources 编译阶段、scheme 的 BlueprintIdentifier 与 native target 一致。
真实打开与编译需在 macOS + Xcode 上执行。
"""

from __future__ import annotations

import argparse
import hashlib
import re
import shutil
import sys
from pathlib import Path

# --------------------------------------------------------------------------
# 常量
# --------------------------------------------------------------------------

ROOT = Path(__file__).resolve().parent.parent          # ios/KitchenMate
PROJ_NAME = "KitchenMate"
BUNDLE_ID = "com.kitchenmate.app"
DEPLOYMENT_TARGET = "17.0"
SWIFT_VERSION = "5.0"
MARKETING_VERSION = "1.0"
BUILD_VERSION = "1"

# 源码分组：(组名, 相对 ROOT 的目录)。目录不存在则跳过。
SOURCE_GROUPS = [
    ("Models", "Models"),
    ("Core", "Core"),
    ("Views", "Views"),
]

# 单文件资源（相对 ROOT 的路径）
RESOURCE_FILES = [
    "Resources/Assets.xcassets",
    "Resources/PrivacyInfo.xcprivacy",
    "Resources/recipes.json",
]

FILE_TYPES = {
    ".swift": "sourcecode.swift",
    ".xcassets": "folder.assetcatalog",
    ".xcprivacy": "text.xml",
    ".json": "text.json",
    ".plist": "text.plist.xml",
}


def uid(key: str) -> str:
    """由 key 派生稳定的 24 位十六进制对象 ID（Xcode 的 UUID 格式）。"""
    return hashlib.md5(key.encode("utf-8")).hexdigest()[:24].upper()


def file_type(path: str) -> str:
    return FILE_TYPES.get(Path(path).suffix, "text")


# --------------------------------------------------------------------------
# 收集源文件
# --------------------------------------------------------------------------


def collect_sources() -> list[tuple[str, list[str]]]:
    """返回 [(组名, [相对 ROOT 的文件路径])]，App.swift 单独成组。"""
    groups: list[tuple[str, list[str]]] = []

    app_swift = ROOT / "App.swift"
    if app_swift.exists():
        groups.append(("", ["App.swift"]))

    for group_name, rel_dir in SOURCE_GROUPS:
        directory = ROOT / rel_dir
        if not directory.is_dir():
            continue
        files = sorted(
            f"{rel_dir}/{p.name}" for p in directory.rglob("*.swift") if p.is_file()
        )
        if files:
            groups.append((group_name, files))

    return groups


def collect_resources() -> list[str]:
    return [p for p in RESOURCE_FILES if (ROOT / p).exists()]


# --------------------------------------------------------------------------
# 生成 pbxproj
# --------------------------------------------------------------------------


def build_pbxproj(groups, resources) -> str:
    project_id = uid("project")
    target_id = uid("target")
    main_group_id = uid("group.main")
    products_group_id = uid("group.products")
    product_ref_id = uid("fileref.product")
    sources_phase_id = uid("phase.sources")
    frameworks_phase_id = uid("phase.frameworks")
    resources_phase_id = uid("phase.resources")
    project_config_list_id = uid("configlist.project")
    target_config_list_id = uid("configlist.target")
    project_debug_id = uid("config.project.debug")
    project_release_id = uid("config.project.release")
    target_debug_id = uid("config.target.debug")
    target_release_id = uid("config.target.release")

    lines: list[str] = []
    add = lines.append

    add("// !$*UTF8*$!")
    add("{")
    add("\tarchiveVersion = 1;")
    add("\tclasses = {")
    add("\t};")
    add("\tobjectVersion = 56;")
    add("\tobjects = {")
    add("")

    # ---------------- PBXBuildFile ----------------
    add("/* Begin PBXBuildFile section */")
    # (buildFileId, 相对 ROOT 的源路径, 编译阶段)
    build_files: list[tuple[str, str, str]] = []
    file_refs: list[tuple[str, str, str, str, str]] = []  # (id, 展示名, 路径, 类型, 组标记)

    for group_name, files in groups:
        for rel in files:
            ref_id = uid(f"fileref.{rel}")
            bf_id = uid(f"buildfile.{rel}")
            build_files.append((bf_id, rel, "Sources"))
            file_refs.append(
                (ref_id, Path(rel).name, Path(rel).name, file_type(rel), group_name)
            )

    for rel in resources:
        ref_id = uid(f"fileref.{rel}")
        bf_id = uid(f"buildfile.{rel}")
        build_files.append((bf_id, rel, "Resources"))
        file_refs.append(
            (ref_id, Path(rel).name, Path(rel).name, file_type(rel), "__resources__")
        )

    for bf_id, rel, phase in build_files:
        add(
            f"\t\t{bf_id} /* {Path(rel).name} in {phase} */ = {{isa = PBXBuildFile; "
            f"fileRef = {uid(f'fileref.{rel}')} /* {Path(rel).name} */; }};"
        )
    add("/* End PBXBuildFile section */")
    add("")

    # ---------------- PBXFileReference ----------------
    add("/* Begin PBXFileReference section */")
    for ref_id, name, path, ftype, _ in file_refs:
        add(
            f"\t\t{ref_id} /* {name} */ = {{isa = PBXFileReference; "
            f"lastKnownFileType = {ftype}; path = \"{path}\"; sourceTree = \"<group>\"; }};"
        )
    info_plist_ref = uid("fileref.Info.plist")
    add(
        f"\t\t{info_plist_ref} /* Info.plist */ = {{isa = PBXFileReference; "
        f"lastKnownFileType = text.plist.xml; path = Info.plist; sourceTree = \"<group>\"; }};"
    )
    add(
        f"\t\t{product_ref_id} /* {PROJ_NAME}.app */ = {{isa = PBXFileReference; "
        f"explicitFileType = wrapper.application; includeInIndex = 0; "
        f"path = {PROJ_NAME}.app; sourceTree = BUILT_PRODUCTS_DIR; }};"
    )
    add("/* End PBXFileReference section */")
    add("")

    # ---------------- PBXFrameworksBuildPhase ----------------
    add("/* Begin PBXFrameworksBuildPhase section */")
    add(f"\t\t{frameworks_phase_id} /* Frameworks */ = {{")
    add("\t\t\tisa = PBXFrameworksBuildPhase;")
    add("\t\t\tbuildActionMask = 2147483647;")
    add("\t\t\tfiles = (")
    add("\t\t\t);")
    add("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
    add("\t\t};")
    add("/* End PBXFrameworksBuildPhase section */")
    add("")

    # ---------------- PBXGroup ----------------
    add("/* Begin PBXGroup section */")
    add(f"\t\t{main_group_id} = {{")
    add("\t\t\tisa = PBXGroup;")
    add("\t\t\tchildren = (")
    for group_name, files in groups:
        if group_name == "":
            add(f"\t\t\t\t{uid(f'fileref.{files[0]}')} /* {Path(files[0]).name} */,")
        else:
            add(f"\t\t\t\t{uid(f'group.{group_name}')} /* {group_name} */,")
    if resources:
        add(f"\t\t\t\t{uid('group.resources')} /* Resources */,")
    add(f"\t\t\t\t{info_plist_ref} /* Info.plist */,")
    add(f"\t\t\t\t{products_group_id} /* Products */,")
    add("\t\t\t);")
    add("\t\t\tsourceTree = \"<group>\";")
    add("\t\t};")

    for group_name, files in groups:
        if group_name == "":
            continue
        add(f"\t\t{uid(f'group.{group_name}')} /* {group_name} */ = {{")
        add("\t\t\tisa = PBXGroup;")
        add("\t\t\tchildren = (")
        for rel in files:
            add(f"\t\t\t\t{uid(f'fileref.{rel}')} /* {Path(rel).name} */,")
        add("\t\t\t);")
        add(f"\t\t\tpath = {group_name};")
        add("\t\t\tsourceTree = \"<group>\";")
        add("\t\t};")

    if resources:
        add(f"\t\t{uid('group.resources')} /* Resources */ = {{")
        add("\t\t\tisa = PBXGroup;")
        add("\t\t\tchildren = (")
        for rel in resources:
            add(f"\t\t\t\t{uid(f'fileref.{rel}')} /* {Path(rel).name} */,")
        add("\t\t\t);")
        add("\t\t\tpath = Resources;")
        add("\t\t\tsourceTree = \"<group>\";")
        add("\t\t};")

    add(f"\t\t{products_group_id} /* Products */ = {{")
    add("\t\t\tisa = PBXGroup;")
    add("\t\t\tchildren = (")
    add(f"\t\t\t\t{product_ref_id} /* {PROJ_NAME}.app */,")
    add("\t\t\t);")
    add("\t\t\tname = Products;")
    add("\t\t\tsourceTree = \"<group>\";")
    add("\t\t};")
    add("/* End PBXGroup section */")
    add("")

    # ---------------- PBXNativeTarget ----------------
    add("/* Begin PBXNativeTarget section */")
    add(f"\t\t{target_id} /* {PROJ_NAME} */ = {{")
    add("\t\t\tisa = PBXNativeTarget;")
    add(
        f"\t\t\tbuildConfigurationList = {target_config_list_id} "
        f"/* Build configuration list for PBXNativeTarget \"{PROJ_NAME}\" */;"
    )
    add("\t\t\tbuildPhases = (")
    add(f"\t\t\t\t{sources_phase_id} /* Sources */,")
    add(f"\t\t\t\t{frameworks_phase_id} /* Frameworks */,")
    add(f"\t\t\t\t{resources_phase_id} /* Resources */,")
    add("\t\t\t);")
    add("\t\t\tbuildRules = (")
    add("\t\t\t);")
    add("\t\t\tdependencies = (")
    add("\t\t\t);")
    add(f"\t\t\tname = {PROJ_NAME};")
    add(f"\t\t\tproductName = {PROJ_NAME};")
    add(f"\t\t\tproductReference = {product_ref_id} /* {PROJ_NAME}.app */;")
    add("\t\t\tproductType = \"com.apple.product-type.application\";")
    add("\t\t};")
    add("/* End PBXNativeTarget section */")
    add("")

    # ---------------- PBXProject ----------------
    add("/* Begin PBXProject section */")
    add(f"\t\t{project_id} /* Project object */ = {{")
    add("\t\t\tisa = PBXProject;")
    add("\t\t\tattributes = {")
    add("\t\t\t\tBuildIndependentTargetsInParallel = 1;")
    add("\t\t\t\tLastSwiftUpdateCheck = 1500;")
    add("\t\t\t\tLastUpgradeCheck = 1500;")
    add("\t\t\t\tTargetAttributes = {")
    add(f"\t\t\t\t\t{target_id} = {{")
    add("\t\t\t\t\t\tCreatedOnToolsVersion = 15.0;")
    add("\t\t\t\t\t};")
    add("\t\t\t\t};")
    add("\t\t\t};")
    add(
        f"\t\t\tbuildConfigurationList = {project_config_list_id} "
        f"/* Build configuration list for PBXProject \"{PROJ_NAME}\" */;"
    )
    add("\t\t\tcompatibilityVersion = \"Xcode 14.0\";")
    add("\t\t\tdevelopmentRegion = en;")
    add("\t\t\thasScannedForEncodings = 0;")
    add("\t\t\tknownRegions = (")
    add("\t\t\t\ten,")
    add("\t\t\t\tBase,")
    add("\t\t\t\t\"zh-Hans\",")
    add("\t\t\t);")
    add(f"\t\t\tmainGroup = {main_group_id};")
    add(f"\t\t\tproductRefGroup = {products_group_id} /* Products */;")
    add("\t\t\tprojectDirPath = \"\";")
    add("\t\t\tprojectRoot = \"\";")
    add("\t\t\ttargets = (")
    add(f"\t\t\t\t{target_id} /* {PROJ_NAME} */,")
    add("\t\t\t);")
    add("\t\t};")
    add("/* End PBXProject section */")
    add("")

    # ---------------- PBXResourcesBuildPhase ----------------
    add("/* Begin PBXResourcesBuildPhase section */")
    add(f"\t\t{resources_phase_id} /* Resources */ = {{")
    add("\t\t\tisa = PBXResourcesBuildPhase;")
    add("\t\t\tbuildActionMask = 2147483647;")
    add("\t\t\tfiles = (")
    for rel in resources:
        add(f"\t\t\t\t{uid(f'buildfile.{rel}')} /* {Path(rel).name} in Resources */,")
    add("\t\t\t);")
    add("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
    add("\t\t};")
    add("/* End PBXResourcesBuildPhase section */")
    add("")

    # ---------------- PBXSourcesBuildPhase ----------------
    add("/* Begin PBXSourcesBuildPhase section */")
    add(f"\t\t{sources_phase_id} /* Sources */ = {{")
    add("\t\t\tisa = PBXSourcesBuildPhase;")
    add("\t\t\tbuildActionMask = 2147483647;")
    add("\t\t\tfiles = (")
    for group_name, files in groups:
        for rel in files:
            add(f"\t\t\t\t{uid(f'buildfile.{rel}')} /* {Path(rel).name} in Sources */,")
    add("\t\t\t);")
    add("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
    add("\t\t};")
    add("/* End PBXSourcesBuildPhase section */")
    add("")

    # ---------------- XCBuildConfiguration ----------------
    common_project = [
        ("ALWAYS_SEARCH_USER_PATHS", "NO"),
        ("ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS", "YES"),
        ("CLANG_ANALYZER_NONNULL", "YES"),
        ("CLANG_ANALYZER_NUMBER_OBJECT_CONVERSION", "YES_AGGRESSIVE"),
        ("CLANG_ENABLE_MODULES", "YES"),
        ("CLANG_ENABLE_OBJC_ARC", "YES"),
        ("CLANG_ENABLE_OBJC_WEAK", "YES"),
        ("CLANG_WARN_BLOCK_CAPTURE_AUTORELEASING", "YES"),
        ("CLANG_WARN_BOOL_CONVERSION", "YES"),
        ("CLANG_WARN_COMMA", "YES"),
        ("CLANG_WARN_CONSTANT_CONVERSION", "YES"),
        ("CLANG_WARN_DEPRECATED_OBJC_IMPLEMENTATIONS", "YES"),
        ("CLANG_WARN_DIRECT_OBJC_ISA_USAGE", "YES_ERROR"),
        ("CLANG_WARN_DOCUMENTATION_COMMENTS", "YES"),
        ("CLANG_WARN_EMPTY_BODY", "YES"),
        ("CLANG_WARN_ENUM_CONVERSION", "YES"),
        ("CLANG_WARN_INFINITE_RECURSION", "YES"),
        ("CLANG_WARN_INT_CONVERSION", "YES"),
        ("CLANG_WARN_NON_LITERAL_NULL_CONVERSION", "YES"),
        ("CLANG_WARN_OBJC_LITERAL_CONVERSION", "YES"),
        ("CLANG_WARN_OBJC_ROOT_CLASS", "YES_ERROR"),
        ("CLANG_WARN_QUOTED_INCLUDE_IN_FRAMEWORK_HEADER", "YES"),
        ("CLANG_WARN_RANGE_LOOP_ANALYSIS", "YES"),
        ("CLANG_WARN_STRICT_PROTOTYPES", "YES"),
        ("CLANG_WARN_SUSPICIOUS_MOVE", "YES"),
        ("CLANG_WARN_UNGUARDED_AVAILABILITY", "YES_AGGRESSIVE"),
        ("CLANG_WARN_UNREACHABLE_CODE", "YES"),
        ("CLANG_WARN__DUPLICATE_METHOD_MATCH", "YES"),
        ("COPY_PHASE_STRIP", "NO"),
        ("ENABLE_STRICT_OBJC_MSGSEND", "YES"),
        ("ENABLE_USER_SCRIPT_SANDBOXING", "YES"),
        ("GCC_C_LANGUAGE_STANDARD", "gnu17"),
        ("GCC_NO_COMMON_BLOCKS", "YES"),
        ("GCC_WARN_64_TO_32_BIT_CONVERSION", "YES"),
        ("GCC_WARN_ABOUT_RETURN_TYPE", "YES_ERROR"),
        ("GCC_WARN_UNDECLARED_SELECTOR", "YES"),
        ("GCC_WARN_UNINITIALIZED_AUTOS", "YES_AGGRESSIVE"),
        ("GCC_WARN_UNUSED_FUNCTION", "YES"),
        ("GCC_WARN_UNUSED_VARIABLE", "YES"),
        ("IPHONEOS_DEPLOYMENT_TARGET", DEPLOYMENT_TARGET),
        ("LOCALIZATION_PREFERS_STRING_CATALOGS", "YES"),
        ("MTL_FAST_MATH", "YES"),
        ("SDKROOT", "iphoneos"),
        ("SWIFT_STRICT_CONCURRENCY", "minimal"),
        ("SWIFT_VERSION", SWIFT_VERSION),
    ]

    project_debug = common_project + [
        ("DEBUG_INFORMATION_FORMAT", "dwarf"),
        ("ENABLE_TESTABILITY", "YES"),
        ("GCC_DYNAMIC_NO_PIC", "NO"),
        ("GCC_OPTIMIZATION_LEVEL", "0"),
        ("GCC_PREPROCESSOR_DEFINITIONS", '(\n\t\t\t\t\t"DEBUG=1",\n\t\t\t\t\t"$(inherited)",\n\t\t\t\t)'),
        ("MTL_ENABLE_DEBUG_INFO", "INCLUDE_SOURCE"),
        ("ONLY_ACTIVE_ARCH", "YES"),
        ("SWIFT_ACTIVE_COMPILATION_CONDITIONS", '"DEBUG $(inherited)"'),
        ("SWIFT_OPTIMIZATION_LEVEL", '"-Onone"'),
    ]

    project_release = common_project + [
        ("DEBUG_INFORMATION_FORMAT", '"dwarf-with-dsym"'),
        ("ENABLE_NS_ASSERTIONS", "NO"),
        ("MTL_ENABLE_DEBUG_INFO", "NO"),
        ("SWIFT_COMPILATION_MODE", "wholeoptimization"),
        ("SWIFT_OPTIMIZATION_LEVEL", '"-O"'),
        ("VALIDATE_PRODUCT", "YES"),
    ]

    common_target = [
        ("ASSETCATALOG_COMPILER_APPICON_NAME", "AppIcon"),
        ("ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME", "AccentColor"),
        ("CODE_SIGN_STYLE", "Automatic"),
        ("CURRENT_PROJECT_VERSION", BUILD_VERSION),
        ("ENABLE_PREVIEWS", "YES"),
        ("GENERATE_INFOPLIST_FILE", "NO"),
        ("INFOPLIST_FILE", "Info.plist"),
        ("LD_RUNPATH_SEARCH_PATHS", '(\n\t\t\t\t\t"$(inherited)",\n\t\t\t\t\t"@executable_path/Frameworks",\n\t\t\t\t)'),
        ("MARKETING_VERSION", MARKETING_VERSION),
        ("PRODUCT_BUNDLE_IDENTIFIER", BUNDLE_ID),
        ("PRODUCT_NAME", '"$(TARGET_NAME)"'),
        ("SUPPORTED_PLATFORMS", '"iphoneos iphonesimulator"'),
        ("SUPPORTS_MACCATALYST", "NO"),
        ("SWIFT_EMIT_LOC_STRINGS", "YES"),
        ("TARGETED_DEVICE_FAMILY", '"1,2"'),
    ]

    add("/* Begin XCBuildConfiguration section */")

    def emit_config(cid: str, name: str, settings: list[tuple[str, str]]) -> None:
        add(f"\t\t{cid} /* {name} */ = {{")
        add("\t\t\tisa = XCBuildConfiguration;")
        add("\t\t\tbuildSettings = {")
        for key, value in settings:
            add(f"\t\t\t\t{key} = {value};")
        add("\t\t\t};")
        add(f"\t\t\tname = {name};")
        add("\t\t};")

    emit_config(project_debug_id, "Debug", project_debug)
    emit_config(project_release_id, "Release", project_release)
    emit_config(target_debug_id, "Debug", common_target)
    emit_config(target_release_id, "Release", common_target)
    add("/* End XCBuildConfiguration section */")
    add("")

    # ---------------- XCConfigurationList ----------------
    add("/* Begin XCConfigurationList section */")
    add(f"\t\t{project_config_list_id} /* Build configuration list for PBXProject \"{PROJ_NAME}\" */ = {{")
    add("\t\t\tisa = XCConfigurationList;")
    add("\t\t\tbuildConfigurations = (")
    add(f"\t\t\t\t{project_debug_id} /* Debug */,")
    add(f"\t\t\t\t{project_release_id} /* Release */,")
    add("\t\t\t);")
    add("\t\t\tdefaultConfigurationIsVisible = 0;")
    add("\t\t\tdefaultConfigurationName = Release;")
    add("\t\t};")

    add(f"\t\t{target_config_list_id} /* Build configuration list for PBXNativeTarget \"{PROJ_NAME}\" */ = {{")
    add("\t\t\tisa = XCConfigurationList;")
    add("\t\t\tbuildConfigurations = (")
    add(f"\t\t\t\t{target_debug_id} /* Debug */,")
    add(f"\t\t\t\t{target_release_id} /* Release */,")
    add("\t\t\t);")
    add("\t\t\tdefaultConfigurationIsVisible = 0;")
    add("\t\t\tdefaultConfigurationName = Release;")
    add("\t\t};")
    add("/* End XCConfigurationList section */")
    add("")

    add("\t};")
    add(f"\trootObject = {project_id} /* Project object */;")
    add("}")
    return "\n".join(lines) + "\n"


# --------------------------------------------------------------------------
# scheme / workspace
# --------------------------------------------------------------------------


def build_scheme(target_id: str) -> str:
    return f"""<?xml version="1.0" encoding="UTF-8"?>
<Scheme
   LastUpgradeVersion = "1500"
   version = "1.7">
   <BuildAction
      parallelizeBuildables = "YES"
      buildImplicitDependencies = "YES">
      <BuildActionEntries>
         <BuildActionEntry
            buildForTesting = "YES"
            buildForRunning = "YES"
            buildForProfiling = "YES"
            buildForArchiving = "YES"
            buildForAnalyzing = "YES">
            <BuildableReference
               BuildableIdentifier = "primary"
               BlueprintIdentifier = "{target_id}"
               BuildableName = "{PROJ_NAME}.app"
               BlueprintName = "{PROJ_NAME}"
               ReferencedContainer = "container:{PROJ_NAME}.xcodeproj">
            </BuildableReference>
         </BuildActionEntry>
      </BuildActionEntries>
   </BuildAction>
   <TestAction
      buildConfiguration = "Debug"
      selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB"
      selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB"
      shouldUseLaunchSchemeArgsEnv = "YES">
      <Testables>
      </Testables>
   </TestAction>
   <LaunchAction
      buildConfiguration = "Debug"
      selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB"
      selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB"
      launchStyle = "0"
      useCustomWorkingDirectory = "NO"
      ignoresPersistentStateOnLaunch = "NO"
      debugDocumentVersioning = "YES"
      debugServiceExtension = "internal"
      allowLocationSimulation = "YES">
      <BuildableProductRunnable
         runnableDebuggingMode = "0">
         <BuildableReference
            BuildableIdentifier = "primary"
            BlueprintIdentifier = "{target_id}"
            BuildableName = "{PROJ_NAME}.app"
            BlueprintName = "{PROJ_NAME}"
            ReferencedContainer = "container:{PROJ_NAME}.xcodeproj">
         </BuildableReference>
      </BuildableProductRunnable>
   </LaunchAction>
   <ProfileAction
      buildConfiguration = "Release"
      shouldUseLaunchSchemeArgsEnv = "YES"
      savedToolIdentifier = ""
      useCustomWorkingDirectory = "NO"
      debugDocumentVersioning = "YES">
      <BuildableProductRunnable
         runnableDebuggingMode = "0">
         <BuildableReference
            BuildableIdentifier = "primary"
            BlueprintIdentifier = "{target_id}"
            BuildableName = "{PROJ_NAME}.app"
            BlueprintName = "{PROJ_NAME}"
            ReferencedContainer = "container:{PROJ_NAME}.xcodeproj">
         </BuildableReference>
      </BuildableProductRunnable>
   </ProfileAction>
   <AnalyzeAction
      buildConfiguration = "Debug">
   </AnalyzeAction>
   <ArchiveAction
      buildConfiguration = "Release"
      revealArchiveInOrganizer = "YES">
   </ArchiveAction>
</Scheme>
"""


WORKSPACE_DATA = """<?xml version="1.0" encoding="UTF-8"?>
<Workspace
   version = "1.0">
   <FileRef
      location = "self:">
   </FileRef>
</Workspace>
"""

WORKSPACE_CHECKS = """<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
\t<key>IDEDidComputeMac32BitWarning</key>
\t<true/>
</dict>
</plist>
"""


# --------------------------------------------------------------------------
# 写盘 / 校验
# --------------------------------------------------------------------------


def write_project() -> Path:
    groups = collect_sources()
    resources = collect_resources()

    proj_dir = ROOT / f"{PROJ_NAME}.xcodeproj"
    if proj_dir.exists():
        shutil.rmtree(proj_dir)
    (proj_dir / "project.xcworkspace" / "xcshareddata").mkdir(parents=True)
    (proj_dir / "xcshareddata" / "xcschemes").mkdir(parents=True)

    (proj_dir / "project.pbxproj").write_text(
        build_pbxproj(groups, resources), encoding="utf-8"
    )
    (proj_dir / "project.xcworkspace" / "contents.xcworkspacedata").write_text(
        WORKSPACE_DATA, encoding="utf-8"
    )
    (proj_dir / "project.xcworkspace" / "xcshareddata" / "IDEWorkspaceChecks.plist").write_text(
        WORKSPACE_CHECKS, encoding="utf-8"
    )
    (proj_dir / "xcshareddata" / "xcschemes" / f"{PROJ_NAME}.xcscheme").write_text(
        build_scheme(uid("target")), encoding="utf-8"
    )
    return proj_dir


def check_project() -> list[str]:
    """校验工程与源码一致性，返回问题列表（空表示通过）。"""
    problems: list[str] = []
    proj_dir = ROOT / f"{PROJ_NAME}.xcodeproj"
    pbx = proj_dir / "project.pbxproj"
    if not pbx.exists():
        return [f"缺少工程文件 {pbx}"]

    text = pbx.read_text(encoding="utf-8")

    # 1. 所有 Swift 源文件都要出现在 Sources 编译阶段
    sources_block = text.split("/* Begin PBXSourcesBuildPhase section */")[-1].split(
        "/* End PBXSourcesBuildPhase section */"
    )[0]
    for group_name, files in collect_sources():
        for rel in files:
            if Path(rel).name not in sources_block:
                problems.append(f"源文件未纳入 Sources 编译阶段: {rel}")

    # 2. 所有被引用的对象 ID 都必须有定义
    #    定义行形如：  <UUID> /* 注释 */ = { ... }    或    <UUID> = { ... }
    define_re = re.compile(r"^\s*([0-9A-F]{24})(?:\s*/\*.*?\*/)?\s*=\s*\{")
    defined: set[str] = set()
    definition_lines: set[int] = set()
    for index, line in enumerate(text.splitlines()):
        match = define_re.match(line)
        if match:
            defined.add(match.group(1))
            definition_lines.add(index)

    token_re = re.compile(r"\b[0-9A-F]{24}\b")
    for index, line in enumerate(text.splitlines()):
        if index in definition_lines:
            # 定义行本身包含自身 ID，跳过；其后的属性行单独扫描
            inline_refs = token_re.findall(line)
            for token in inline_refs:
                if token != define_re.match(line).group(1) and token not in defined:
                    problems.append(f"引用了未定义的对象 ID: {token}")
            continue
        for token in token_re.findall(line):
            if token not in defined:
                problems.append(f"引用了未定义的对象 ID: {token}")

    # 3. scheme 必须指向 native target
    scheme = proj_dir / "xcshareddata" / "xcschemes" / f"{PROJ_NAME}.xcscheme"
    if not scheme.exists():
        problems.append("缺少共享 scheme")
    else:
        s_text = scheme.read_text(encoding="utf-8")
        target_id = uid("target")
        if target_id not in s_text:
            problems.append("scheme 的 BlueprintIdentifier 与 native target 不一致")
        if f"{PROJ_NAME}.app" not in s_text:
            problems.append("scheme 缺少 BuildableName")

    # 4. Info.plist 必须存在
    if not (ROOT / "Info.plist").exists():
        problems.append("缺少 Info.plist")

    return problems


def main() -> int:
    parser = argparse.ArgumentParser(description="生成 / 校验 KitchenMate.xcodeproj")
    parser.add_argument("--check", action="store_true", help="只校验，不写盘")
    args = parser.parse_args()

    if args.check:
        problems = check_project()
        if problems:
            print("❌ 工程校验未通过：")
            for p in problems:
                print(f"  - {p}")
            return 1
        print("✅ 工程文件与源码一致")
        return 0

    proj_dir = write_project()
    groups = collect_sources()
    swift_count = sum(len(f) for _, f in groups)
    print(f"✅ 已生成 {proj_dir}")
    print(f"   纳入 Swift 源文件 {swift_count} 个 / 资源 {len(collect_resources())} 个")

    problems = check_project()
    if problems:
        print("⚠️ 自检发现问题：")
        for p in problems:
            print(f"  - {p}")
        return 1
    print("✅ 自检通过")
    return 0


if __name__ == "__main__":
    sys.exit(main())
