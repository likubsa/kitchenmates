# 厨伴 KitchenMate · iOS 工程

> SwiftUI + SwiftData 实现的厨房助手。**纯本地存储**（无云端、无后端、无同步），内置 374 道 HowToCook 菜谱。部署目标 iOS 17.0，覆盖 iOS 18 / 27。

---

## ⚠️ 环境边界（请先读）

本工程是**真实源码 + 可直接打开的 Xcode 工程**，由移动应用开发专家 Skill 生成。

- 本机（Windows）**无 Xcode / iOS SDK / Swift 工具链**，因此本机不能直接真实编译
- 真实编译已由 GitHub Actions macOS runner 完成：run `50242136890`（commit `16a336e`）五个 Job 全绿，
  `swift test` 34 例、模拟器 `xcodebuild` 与 `-sdk iphoneos` 未签名 IPA 构建均成功
- 仍需真机验证：首次启动菜谱导入、UI 运行时行为、Sideloadly/SideStore 签名续期、iOS 18 / 27 兼容性；
  提审仍必须在 **macOS + Xcode** 上执行

### 本地已做的验证

> **一条命令跑完当前机器上所有能跑的检查**（跨平台，自动跳过跑不了的）：
>
> ```bash
> cd <仓库根目录>
> python tools/verify_all.py          # 全量
> python tools/verify_all.py --fast   # 跳过浏览器回归，约 3 秒
> ```
>
> 完整说明见 [`docs/验证指南.md`](../../docs/验证指南.md)。

| 工具 | 作用 | 覆盖 |
|---|---|---|
| `tools/verify_all.py` | **验证驱动器（推荐入口）** | 编排下列全部检查，按平台自动判定跳过/执行，输出汇总与退出码 |
| `check_consistency.py` | 静态一致性检查 | 23 个 Swift 文件（19 App + 4 测试）的括号配平（含多行字符串）、类型/方法引用、`@Relationship` inverse、`@Bindable` 用法、Info.plist 权限键、隐私清单、Package.swift 清单、测试覆盖度 |
| `tools/pbxproj_lint.py` | Xcode 工程结构校验 | 自研 OpenStep plist 解析器 → plist 语法、对象引用完整性、target 配置链路、**Sources 阶段与磁盘源码是否一致**、scheme 指向 |
| `tools/selftest_lint.py` | 校验器自检 | 反向注入 4 类错误，确认校验器不是「永远通过」 |
| `tools/generate_xcodeproj.py --check` | 工程与源码一致性 | 源码增删后 CI 会立刻失败，提醒重新生成工程 |

```bash
python check_consistency.py              # 静态一致性
python tools/pbxproj_lint.py             # 工程结构
python tools/selftest_lint.py            # 校验器自检
python tools/generate_xcodeproj.py       # 重新生成工程
```

**这些都不能替代 Xcode 编译。** 首次 `xcodebuild` 仍可能报出类型推断或并发检查相关的错误。

### 没有 Mac 怎么验证 App 编译？

`.github/workflows/ios.yml` 已配置 **macos-latest** runner，把仓库推上 GitHub 后，
Actions 会自动跑 `swift test`（34 个用例）、模拟器 `xcodebuild`，以及 `-sdk iphoneos`
未签名真机包构建。Job 摘要里可下载 **`.app` 产物**与 **未签名 IPA**。
当前仓库为 `https://github.com/likubsa/kitchenmates`，最新全绿 run 为
<https://github.com/likubsa/kitchenmates/actions/runs/50242136890>。
无 Mac 真机安装步骤见 `docs/验证指南.md` §4.5 / §4.6；当前国区搜不到 `LocalDevVPN` 时推荐 §4.6 Sideloadly。

---

## 在 Xcode 中打开

### 方式一（推荐）— 直接打开已生成的工程

```bash
open ios/KitchenMate/KitchenMate.xcodeproj
```

工程已包含全部 19 个 Swift 源文件、`Info.plist`、`Assets.xcassets`、`PrivacyInfo.xcprivacy`、
内置菜谱资源 `Resources/recipes.json` 与共享 scheme（`KitchenMate`），无需任何手工配置即可 Run。
首次启动由 `BuiltinRecipeLoader` 把 374 道菜谱写入 SwiftData（仅在菜谱库为空时执行）。

打开后只需做两件事：
1. **Signing & Capabilities** → 选择你的 Team（Bundle ID 已设为 `com.kitchenmate.app`）
2. 运行 → 选任意 iOS 17+ 模拟器

> App 图标目前是占位（`AppIcon.appiconset` 内无图），上架前需补 1024×1024 无 alpha 通道的 PNG。

### 方式二 — 只跑核心逻辑（无需 Xcode 工程、无需模拟器）

```bash
cd ios/KitchenMate
swift test          # 34 个单元测试，覆盖推荐引擎、盘点引擎与菜谱四段详情
```

SPM 目标只包含三个文件（`Models/DomainModels.swift` + 两个纯函数引擎），
因此在 macOS 上秒级跑完。UI 层不在此目标内 —— 用 `xcodebuild` 验证。

### 方式三 — 命令行构建

```bash
xcodebuild -project ios/KitchenMate/KitchenMate.xcodeproj \
           -scheme KitchenMate \
           -destination 'generic/platform=iOS Simulator' \
           CODE_SIGNING_ALLOWED=NO build
```

---

## 单元测试

`Tests/KitchenMateCoreTests/` 覆盖两个纯函数引擎与菜谱详情结构（34 个用例）：

**`RecommendationEngineTests`**（11）
- 匹配度公式：全齐 100%、缺厨具半权（1/1.5 → 67%）、全缺 0%
- 食材按来源匹配（调味品来源的食材不能用冰箱同名食材顶替）
- 缺失食材给出替代建议（`香醋 → 白醋或柠檬汁`）
- 快照过滤：数量为 0 的食材、未拥有的厨具都不计入
- 排序：可做优先 → 缺口少 → 匹配度高 → 耗时短；筛选器 `.readyOnly` / `.almostReady` / `.category`

**`InventoryEngineTests`**（19）
- 周期公式：人数系数、做饭频率系数、类别权重、上下限截断
- 提醒状态：周期内 / 今天 / 明天 / 已逾期
- 漂移检测：存量与上次盘点不一致
- 盘点落地：冰箱删除 vs 厨房置为「未拥有」、「确认无更新」只推进时间

**`RecipeDetailTests`**（4）
- 四段结构（材料 / 处理 / 配比 / 烹饪）JSON 解码
- `encode → decode` 往返一致
- 可选数值与 nil 保留、空数组结构可解码

测试用**内存态 `ModelContainer`**，与 App 真实运行的关系行为一致。测试目标只编译纯逻辑文件，
`BuiltinRecipeLoader` 的运行时导入仍需 `xcodebuild` / 真机验证。

---

## CI 与发布

### CI（`.github/workflows/ios.yml`）

| Job | Runner | 内容 |
|---|---|---|
| `static-check` | ubuntu | 静态检查 + 工程结构校验 + 校验器自检 + Demo JS 语法（秒级） |
| `demo-test` | ubuntu | `verify_all` 内部拉起静态服务，Chrome 跑 Demo 37 项 + PWA 18 项断言 |
| `unsigned-ipa` | macOS | **唯一必需的 macOS Job**：`swift test`（34 例）+ `-sdk iphoneos` 真机构建 → 未签名 IPA，同时承担完整编译门禁 |
| `ios-build` | macOS | 串行排在 `unsigned-ipa` 之后的模拟器 `xcodebuild`（可选产物，`continue-on-error`，不阻断 runner 排队失败） |

无 Mac 如何在 iPhone 上跑原生 App：用 `unsigned-ipa` Job 的产物 + 本机签名工具。
推荐 `docs/验证指南.md` §4.6 的 **Sideloadly 路线**（Windows + 免费 Apple ID，不依赖 LocalDevVPN）；
若已装过 LocalDevVPN，可走 §4.5 的 SideStore 手机端续签。两条路线都不需要自己的 Mac。

### Fastlane（`fastlane/Fastfile`）

```bash
fastlane ios ci_build   # 无签名构建冒烟
fastlane ios beta       # 上传 TestFlight
fastlane ios release    # 上传并提交审核
```

证书用 `match` 管理（加密存 Git，CI 用 `MATCH_PASSWORD` 解密）。
**私钥与密钥不要写进仓库**，只给生成与配置方法。

---

## 目录结构

```
ios/KitchenMate/
├── KitchenMate.xcodeproj/          脚本生成的 Xcode 工程（pbxproj + workspace + 共享 scheme）
├── App.swift                       入口 + 依赖注入（ModelContainer / RootView / TabView）
├── Info.plist                      权限说明与 Bundle 键（无后端配置）
├── Package.swift                   SPM 定义（纯逻辑目标 + 测试目标）
├── check_consistency.py            静态一致性检查器
├── Models/
│   └── DomainModels.swift          SwiftData 实体：分区/门/层/食材/厨房物品/菜谱
│                                   + HouseholdProfile / InventoryCheckin / StorageSlot
│                                   + RecipeDetail（四段详情 JSON Blob）
├── Core/
│   ├── KitchenStore.swift          @Observable 主状态容器（唯一业务入口，无同步层）
│   ├── RecommendationEngine.swift  本地规则推荐引擎（纯函数，可单测）
│   ├── InventoryEngine.swift       周期盘点引擎（纯函数，可单测）
│   ├── BuiltinRecipeLoader.swift   首次启动从 bundle 导入 374 道内置菜谱
│   ├── ImageStore.swift            厨具实物图片：压缩 + 本地沙盒（不上传）
│   ├── NotificationService.swift   本地通知排程（离线也能准时提醒）
│   ├── FridgeRecognitionService.swift  Vision / Core ML 冰箱识别
│   └── SeedData.swift              首次启动演示数据（冰箱结构 + 盘点记录，菜谱交给 Loader）
├── Views/
│   ├── DesignSystem.swift          设计令牌与通用组件
│   ├── FridgeView.swift            冰箱页（分层 + 门储物格 + 拖拽换层）
│   ├── KitchenView.swift           厨房页（厨具/调料/常备 + 实物图片）
│   ├── DiscoverView.swift          发现页（推荐流 + 菜谱四段详情）
│   ├── MeView.swift                我的（周期盘点面板 +「仅本机」存储说明 + 设置）
│   ├── CheckinView.swift           盘点页 + 厨具图片选择器 + 相机包装
│   ├── FoodItemEditorSheet.swift   食材编辑 / 添加
│   └── RecipeEditorSheet.swift     菜谱编辑 / 建模入口（含门格编辑）
├── Resources/
│   ├── Assets.xcassets/            AppIcon + AccentColor（与设计系统主色一致）
│   ├── PrivacyInfo.xcprivacy       隐私清单（Required Reason API 声明）
│   └── recipes.json                374 道内置菜谱（构建期生成，只读随包资源）
├── Tests/KitchenMateCoreTests/     单元测试（34 个用例，含 RecipeDetailTests）
├── tools/
│   ├── generate_xcodeproj.py       工程生成器（幂等）
│   ├── pbxproj_lint.py             工程结构校验（自研 plist 解析器）
│   └── selftest_lint.py            校验器反向注入自检
└── fastlane/                       归档 / TestFlight / 上架流水线
```

---

## 架构要点

### 1. 依赖注入链

```
ModelContainer(+ 首次启动 BuiltinRecipeLoader) → KitchenStore → Views
```

`RootView.bootstrap()` 构建依赖图并注入 SwiftUI 环境。**没有网络监控、没有同步协调器**。

### 2. 本地写路径

任何写操作：**SwiftData 事务落盘 → 更新内存态**。没有 oplog、没有后台推送、没有重试队列，
因此离线与在线行为完全一致。用户数据 100% 留在这台设备。

### 3. 推荐引擎是纯函数

`RecommendationEngine` 不依赖数据库与网络，只接收 `KitchenSnapshot` 值类型，
因此可脱离 App 单独单测，也是 Demo 中 HTML 版算法的 1:1 移植。

### 4. 内置菜谱如何落库

`Resources/recipes.json`（374 道，来自 HowToCook，锁定 commit `d9766cb`）由
`BuiltinRecipeLoader.installIfNeeded` 在首次启动时读取：

- 四段详情编码为 `RecipeDetail` JSON Blob，存进 `Recipe.detailJSON` 供详情页展示
- 食材 / 厨具 / 步骤拆成 SwiftData 关系，供推荐引擎匹配
- **只在菜谱库为空时导入**，不覆盖用户自定义菜谱；解析失败不阻塞启动

### 5. SwiftData 主键命名

领域主键用 `uuid` 而非 `id` —— `@Model` 类通过 `PersistentModel` 已获得 `id`
（`PersistentIdentifier`），自定义 `id` 会产生见证歧义。

### 6. 工程文件为什么是生成的

`.xcodeproj/project.pbxproj` 是 OpenStep plist 文本，可以用脚本生成。
好处是**源码增删文件后重新跑一次脚本，工程与代码永远同步**，
不会出现「Xcode 里文件是红的、文件在磁盘上却存在」的经典脱节问题。
详见 `docs/技术方案.md` 第 9.1 节。

---

## 二期 AI 工具（尚未实现）

联网默认开启，但**只有 AI 工具会发网络请求**，核心功能不依赖网络：

- 按现有食材生成菜谱
- 拍照菜谱页解析成四段结构
- API Key 由用户自带，存 Keychain，**不写入仓库、不上传**

没有 Key 或没网时，内置菜谱与本地推荐照常可用。这是代码层面的约束，不是系统级网络锁。

---

## 后续步骤

1. 从 Actions run `50242136890` 下载 **KitchenMate-unsigned-IPA**，按 `docs/验证指南.md` §4.6 用 Sideloadly 装到 iPhone（推荐）
2. 真机检查首次启动菜谱导入：发现页应显示 374 道，详情可见四段结构
3. 真机验证 Sideloadly 7 天续签、iOS 18 / 27 兼容性；如已有 LocalDevVPN 也可验证 SideStore 路线
4. 如需本地复核，在 macOS + Xcode 打开 `KitchenMate.xcodeproj` 运行一次，并执行 `cd ios/KitchenMate && swift test`
5. 补齐 UI 测试（XCUITest）与快照测试
6. 二期：实现用户自带 Key 的 AI 工具（见上节）
7. 准备 App Store 材料（见 `docs/技术方案.md` 第十节），用 `fastlane match init` 建立证书仓库
