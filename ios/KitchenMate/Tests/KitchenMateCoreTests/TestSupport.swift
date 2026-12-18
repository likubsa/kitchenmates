import Foundation
import SwiftData
import XCTest

// 同一份测试既能在 SPM 包（模块名 KitchenMateCore）里跑，
// 也能在 Xcode 的 App target（模块名 KitchenMate）里跑。
#if canImport(KitchenMateCore)
@testable import KitchenMateCore
#else
@testable import KitchenMate
#endif

/// 测试用环境：内存态 SwiftData 容器
///
/// 用内存容器而不是直接 new 模型对象，因为关系（ingredients / tools / shelf）
/// 在有上下文时行为才与 App 真实运行一致。
@MainActor
final class TestEnvironment {
    let container: ModelContainer
    let context: ModelContext

    init() throws {
        let schema = Schema([
            FridgeCompartment.self,
            FridgeDoor.self,
            Shelf.self,
            FoodItem.self,
            KitchenItem.self,
            Recipe.self,
            RecipeIngredient.self,
            RecipeTool.self,
            RecipeStep.self,
            HouseholdProfile.self,
            InventoryCheckin.self
        ])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        container = try ModelContainer(for: schema, configurations: [configuration])
        context = container.mainContext
    }
}

enum TestDate {
    /// 固定基准时间（本地时区正午），避免测试运行时刻不同导致的时差抖动，
    /// 也避开夏令时切换日（23/25 小时）带来的 ±1 天误差。
    static var base: Date {
        var components = DateComponents()
        components.year = 2026
        components.month = 12
        components.day = 15
        components.hour = 12
        return Calendar.current.date(from: components)!
    }

    static func daysAgo(_ days: Int, from date: Date = base) -> Date {
        Calendar.current.date(byAdding: .day, value: -days, to: date)!
    }
}
