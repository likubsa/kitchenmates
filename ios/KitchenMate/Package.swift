// swift-tools-version: 5.9
import PackageDescription

/// SPM 包定义。
///
/// 用途：**在 macOS 上直接跑纯逻辑层的单元测试**（`swift test`），
/// 不需要打开 Xcode 工程，也不需要 iOS 模拟器。
///
/// 为什么只包含三个文件
/// --------------------
/// 目标是把「可在命令行验证的纯逻辑」与「必须在 Xcode 里编译的 UI 层」分开：
/// - `Models/DomainModels.swift`   —— SwiftData 实体，macOS 14+ 可用
/// - `Core/RecommendationEngine.swift` —— 纯函数，只依赖 Foundation
/// - `Core/InventoryEngine.swift`      —— 纯函数，只依赖 Foundation / SwiftData
///
/// 其余文件（App.swift、Views/、ImageStore、FridgeRecognitionService 等）
/// 依赖 UIKit / AVFoundation / Vision，**只能在 iOS target 中编译**，
/// 因此由 `KitchenMate.xcodeproj` 承载，不进入本 SPM 目标。
///
/// 重要提示
/// --------
/// `swift test` 只能验证纯逻辑层。**UI 层的编译验证必须用**
/// ```bash
/// xcodebuild -project KitchenMate.xcodeproj -scheme KitchenMate \
///   -destination 'generic/platform=iOS Simulator' build
/// ```
/// 两者互补，谁也替代不了谁。
let package = Package(
    name: "KitchenMate",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "KitchenMateCore", targets: ["KitchenMateCore"])
    ],
    targets: [
        .target(
            name: "KitchenMateCore",
            path: ".",
            exclude: [
                "App.swift",
                "Info.plist",
                "KitchenMate.xcodeproj",
                "Resources",
                "Views",
                "Tests",
                "fastlane",
                "tools",
                "check_consistency.py"
            ],
            sources: [
                "Models/DomainModels.swift",
                "Core/RecommendationEngine.swift",
                "Core/InventoryEngine.swift",
                "Core/FridgeStylePlan.swift",
                "Core/ConsumeParser.swift"
            ]
        ),
        .testTarget(
            name: "KitchenMateCoreTests",
            dependencies: ["KitchenMateCore"],
            path: "Tests/KitchenMateCoreTests"
        )
    ]
)
