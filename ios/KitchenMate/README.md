# 厨伴 KitchenMate · iOS 工程

> SwiftUI + SwiftData 实现的厨房助手。离线优先，云端为可选增强。

---

## ⚠️ 环境边界（请先读）

本工程是**真实源码 + 可直接打开的 Xcode 工程**，由移动应用开发专家 Skill 生成。

- 本机（Windows）**无 Xcode / iOS SDK / Swift 工具链**，因此**未经过真实编译验证**
- 已做的是**结构级静态验证**（见下文「本地已做的验证」），能把绝大多数低级错误挡在编译之前
- 真实构建、打包、提审必须在 **macOS + Xcode** 上执行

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
| `check_consistency.py` | 静态一致性检查 | 22 个 Swift 文件的括号配平、类型/方法引用、`@Relationship` inverse、`@Bindable` 用法、Info.plist 权限键、隐私清单、Package.swift 清单、测试覆盖度 |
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
Actions 会自动跑 `swift test`（30 个用例）与 `xcodebuild`（真实编译 App target），
并在 Job 摘要里提供 **`.app` 产物**下载。步骤见 `docs/验证指南.md` §4。

---

## 在 Xcode 中打开

### 方式一（推荐）— 直接打开已生成的工程

```bash
open ios/KitchenMate/KitchenMate.xcodeproj
```

工程已包含全部 18 个 Swift 源文件、`Info.plist`、`Assets.xcassets`、`PrivacyInfo.xcprivacy`
与共享 scheme（`KitchenMate`），无需任何手工配置即可 Run。

打开后只需做两件事：
1. **Signing & Capabilities** → 选择你的 Team（Bundle ID 已设为 `com.kitchenmate.app`）
2. 运行 → 选任意 iOS 17+ 模拟器

> App 图标目前是占位（`AppIcon.appiconset` 内无图），上架前需补 1024×1024 无 alpha 通道的 PNG。

### 方式二 — 只跑核心逻辑（无需 Xcode 工程、无需模拟器）

```bash
cd ios/KitchenMate
swift test          # 30 个单元测试，覆盖推荐引擎与盘点引擎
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

`Tests/KitchenMateCoreTests/` 覆盖两个纯函数引擎（30 个用例）：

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

测试用**内存态 `ModelContainer`**，与 App 真实运行的关系行为一致。

---

## CI 与发布

### CI（`.github/workflows/ios.yml`）

| Job | Runner | 内容 |
|---|---|---|
| `static-check` | ubuntu | 静态检查 + 工程结构校验 + 校验器自检 + Demo JS 语法（秒级） |
| `core-tests` | macOS | `swift test` |
| `ios-build` | macOS | `xcodebuild` 模拟器构建（模拟器用 `generic/platform=iOS Simulator`，不绑定机型名） |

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
├── Info.plist                      权限说明、Bundle 键、Supabase 配置占位
├── Package.swift                   SPM 定义（纯逻辑目标 + 测试目标）
├── check_consistency.py            静态一致性检查器
├── Models/
│   └── DomainModels.swift          SwiftData 实体：分区/门/层/食材/厨房物品/菜谱
│                                   + HouseholdProfile / InventoryCheckin / StorageSlot
├── Core/
│   ├── KitchenStore.swift          @Observable 主状态容器（MVVM 的 VM 层）
│   ├── RecommendationEngine.swift  本地规则推荐引擎（纯函数，可单测）
│   ├── InventoryEngine.swift       周期盘点引擎（纯函数，可单测）
│   ├── ImageStore.swift            厨具实物图片：压缩 / 本地沙盒 / Storage 上传
│   ├── NotificationService.swift   本地通知排程（离线也能准时提醒）
│   ├── SyncCoordinator.swift       离线优先同步协调器 + Supabase REST 客户端
│   ├── FridgeRecognitionService.swift  Vision / Core ML 冰箱识别
│   └── SeedData.swift              首次启动演示数据（含门格与盘点记录）
├── Views/
│   ├── DesignSystem.swift          设计令牌与通用组件
│   ├── FridgeView.swift            冰箱页（分层 + 门储物格 + 拖拽换层）
│   ├── KitchenView.swift           厨房页（厨具/调料/常备 + 实物图片）
│   ├── DiscoverView.swift          发现页（推荐流 + 菜谱详情）
│   ├── MeView.swift                我的（周期盘点面板 + 同步状态 + 设置）
│   ├── CheckinView.swift           盘点页 + 厨具图片选择器 + 相机包装
│   ├── FoodItemEditorSheet.swift   食材编辑 / 添加
│   └── RecipeEditorSheet.swift     菜谱编辑 / 建模入口（含门格编辑）
├── Resources/
│   ├── Assets.xcassets/            AppIcon + AccentColor（与设计系统主色一致）
│   └── PrivacyInfo.xcprivacy       隐私清单（Required Reason API 声明）
├── Tests/KitchenMateCoreTests/     单元测试（30 个用例）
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
NetworkMonitor → SupabaseBackend → SyncCoordinator → KitchenStore
```

`RootView.bootstrap()` 构建依赖图并注入 SwiftUI 环境。

### 2. 离线优先写路径

任何写操作：**SwiftData 落盘 → 更新内存态 → 入 oplog 队列 → 若在线则后台推送**。
断网时前两步照常成功，用户无感知。

### 3. 推荐引擎是纯函数

`RecommendationEngine` 不依赖数据库与网络，只接收 `KitchenSnapshot` 值类型，
因此可脱离 App 单独单测，也是 Demo 中 HTML 版算法的 1:1 移植。

### 4. SwiftData 主键命名

领域主键用 `uuid` 而非 `id` —— `@Model` 类通过 `PersistentModel` 已获得 `id`
（`PersistentIdentifier`），自定义 `id` 会产生见证歧义。云端同步时映射为 `id` 列。

### 5. 工程文件为什么是生成的

`.xcodeproj/project.pbxproj` 是 OpenStep plist 文本，可以用脚本生成。
写成生成器的好处是**源码增删文件后重新跑一次脚本，工程与代码永远同步**，
不会出现「Xcode 里文件是红的、文件在磁盘上却存在」的经典脱节问题。
详见 `docs/技术方案.md` 第 9.1 节。

---

## 配置 Supabase

`Info.plist` 中的 `SUPABASE_URL` / `SUPABASE_ANON_KEY` 走 Xcode 变量插值。
在 **Build Settings → Info.plist → SUPABASE_URL** 填入你的项目地址即可。

**不要**把 `service_role` key 放进 App —— 它必须只存在于 Edge Function 的环境变量中。

---

## 后续步骤

1. 在 macOS + Xcode 打开 `KitchenMate.xcodeproj`，运行一次确认编译通过
2. `cd ios/KitchenMate && swift test` 确认 30 个单元测试通过
3. 补齐单元测试之外的 UI 测试（XCUITest）与快照测试
4. 接入真实 Supabase 项目并配置 RLS（见 `docs/技术方案.md` 第七节）
5. 准备 App Store 材料（见 `docs/技术方案.md` 第十节）
6. 用 `fastlane match init` 建立证书仓库，再跑 `fastlane ios beta`
