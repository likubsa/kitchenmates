import SwiftData
import XCTest

#if canImport(KitchenMateCore)
@testable import KitchenMateCore
#else
@testable import KitchenMate
#endif

/// 周期盘点引擎测试
///
/// 周期公式：7 天 × 人数系数 × 做饭频率系数 × 类别权重，并按类别上下限截断。
/// 基准：1 人 / 每周 3 次 → 冰箱食材 7 天。
@MainActor
final class InventoryEngineTests: XCTestCase {

    private var env: TestEnvironment!

    override func setUpWithError() throws {
        env = try TestEnvironment()
    }

    override func tearDownWithError() throws {
        env = nil
    }

    // MARK: - 周期公式

    func testSizeFactorDecreasesWithMoreMembers() {
        XCTAssertEqual(HouseholdProfile(memberCount: 1).sizeFactor(), 1.0, accuracy: 0.0001)
        XCTAssertEqual(HouseholdProfile(memberCount: 2).sizeFactor(), 0.92, accuracy: 0.0001)
        XCTAssertEqual(HouseholdProfile(memberCount: 6).sizeFactor(), 0.70, accuracy: 0.0001)
    }

    /// 人数超出 1...6 时按边界取值，不崩溃
    func testSizeFactorClampsOutOfRangeMemberCount() {
        XCTAssertEqual(HouseholdProfile(memberCount: 0).sizeFactor(), 1.0, accuracy: 0.0001)
        XCTAssertEqual(HouseholdProfile(memberCount: 99).sizeFactor(), 0.70, accuracy: 0.0001)
    }

    /// 2 人 / 每周 3 次：7 × 0.84 × 0.85 = 4.998 → 5 天
    func testBaseCycleDaysForTwoMembers() {
        let profile = HouseholdProfile(memberCount: 2, cookFrequency: .threeTimes)
        XCTAssertEqual(profile.baseCycleDays(), 5)
    }

    /// 1 人 / 每周 3 次：7 × 1.0 × 0.85 = 5.95 → 6 天
    /// （注：7 天是公式系数基准，经频率系数 0.85 折算后为 6 天）
    func testBaseCycleDaysForBenchmarkProfile() {
        let profile = HouseholdProfile(memberCount: 1, cookFrequency: .threeTimes)
        XCTAssertEqual(profile.baseCycleDays(), 6)
    }

    /// 做饭越频繁 → 周期越短
    func testHigherCookFrequencyShorterCycle() {
        let daily = HouseholdProfile(memberCount: 2, cookFrequency: .daily)
        let rare = HouseholdProfile(memberCount: 2, cookFrequency: .rare)
        XCTAssertLessThan(daily.baseCycleDays(), rare.baseCycleDays())
    }

    /// 类别权重：冰箱 < 常备 < 调味品 < 厨具
    func testCycleDaysByCategoryWeight() {
        let profile = HouseholdProfile(memberCount: 2, cookFrequency: .threeTimes)

        XCTAssertEqual(profile.cycleDays(for: .fridge), 5)        // 5 × 1.0
        XCTAssertEqual(profile.cycleDays(for: .staple), 10)       // 5 × 2.0
        XCTAssertEqual(profile.cycleDays(for: .seasoning), 13)    // 5 × 2.6
        XCTAssertEqual(profile.cycleDays(for: .cookware), 23)     // 5 × 4.5
    }

    /// 任何画像下周期都落在类别的上下限之间
    func testCycleDaysAlwaysWithinBounds() {
        for members in 1...6 {
            for frequency in CookFrequency.allCases {
                let profile = HouseholdProfile(memberCount: members, cookFrequency: frequency)
                for kind in InventoryKind.allCases {
                    let days = profile.cycleDays(for: kind)
                    XCTAssertGreaterThanOrEqual(days, kind.minCycleDays, "\(kind) 低于下限")
                    XCTAssertLessThanOrEqual(days, kind.maxCycleDays, "\(kind) 高于上限")
                }
            }
        }
    }

    // MARK: - 提醒状态

    private func reminder(daysSinceLastCheck: Int, count: Int = 3) -> InventoryReminder {
        let profile = HouseholdProfile(memberCount: 2, cookFrequency: .threeTimes)
        let checkin = InventoryCheckin(
            kind: .fridge,
            lastCheckedAt: TestDate.daysAgo(daysSinceLastCheck),
            lastCount: count
        )
        return InventoryEngine.reminder(
            kind: .fridge,
            profile: profile,
            checkin: checkin,
            currentCount: count,
            now: TestDate.base
        )
    }

    func testReminderInsideCycleIsOk() {
        let reminder = self.reminder(daysSinceLastCheck: 1)
        XCTAssertEqual(reminder.cycleDays, 5)
        XCTAssertEqual(reminder.daysLeft, 4)
        XCTAssertEqual(reminder.status, .ok)
        XCTAssertFalse(reminder.needsAttention)
    }

    func testReminderDueToday() {
        let reminder = self.reminder(daysSinceLastCheck: 5)
        XCTAssertEqual(reminder.daysLeft, 0)
        XCTAssertEqual(reminder.status, .today)
        XCTAssertTrue(reminder.needsAttention)
    }

    func testReminderDueTomorrow() {
        let reminder = self.reminder(daysSinceLastCheck: 4)
        XCTAssertEqual(reminder.daysLeft, 1)
        XCTAssertEqual(reminder.status, .soon)
        XCTAssertTrue(reminder.needsAttention)
    }

    func testReminderOverdue() {
        let reminder = self.reminder(daysSinceLastCheck: 10)
        XCTAssertEqual(reminder.daysLeft, -5)
        XCTAssertEqual(reminder.status, .overdue)
        XCTAssertTrue(reminder.needsAttention)
    }

    /// 存量与上次盘点不一致 → 需要提醒用户复核
    func testDriftDetectedWhenCountChanged() {
        let reminder = self.reminder(daysSinceLastCheck: 1, count: 3)
        XCTAssertFalse(reminder.hasDrift)

        let changed = InventoryEngine.reminder(
            kind: .fridge,
            profile: HouseholdProfile(memberCount: 2, cookFrequency: .threeTimes),
            checkin: InventoryCheckin(
                kind: .fridge,
                lastCheckedAt: TestDate.daysAgo(1),
                lastCount: 3
            ),
            currentCount: 5,
            now: TestDate.base
        )
        XCTAssertTrue(changed.hasDrift)
    }

    /// 从未盘点过 → 以今天为基准，视为「刚刚盘点完」
    func testReminderWithoutCheckinStartsFromNow() {
        let reminder = InventoryEngine.reminder(
            kind: .fridge,
            profile: HouseholdProfile(memberCount: 2, cookFrequency: .threeTimes),
            checkin: nil,
            currentCount: 2,
            now: TestDate.base
        )
        XCTAssertEqual(reminder.daysLeft, 5)
        XCTAssertEqual(reminder.status, .ok)
    }

    // MARK: - 提醒列表

    func testPendingRemindersAreFilteredAndSorted() {
        let profile = HouseholdProfile(memberCount: 2, cookFrequency: .threeTimes)
        let checkins: [InventoryKind: InventoryCheckin] = [
            .fridge: InventoryCheckin(kind: .fridge, lastCheckedAt: TestDate.daysAgo(10), lastCount: 3),
            .staple: InventoryCheckin(kind: .staple, lastCheckedAt: TestDate.daysAgo(1), lastCount: 1),
            .seasoning: InventoryCheckin(kind: .seasoning, lastCheckedAt: TestDate.daysAgo(13), lastCount: 2),
            .cookware: InventoryCheckin(kind: .cookware, lastCheckedAt: TestDate.daysAgo(1), lastCount: 4)
        ]
        let counts: [InventoryKind: Int] = [.fridge: 3, .staple: 1, .seasoning: 2, .cookware: 4]

        let all = InventoryEngine.allReminders(
            profile: profile,
            checkins: checkins,
            counts: counts,
            now: TestDate.base
        )
        XCTAssertEqual(all.count, InventoryKind.allCases.count)
        // 按剩余天数升序
        XCTAssertEqual(all.map { $0.daysLeft }, all.map { $0.daysLeft }.sorted())

        let pending = InventoryEngine.pendingReminders(
            profile: profile,
            checkins: checkins,
            counts: counts,
            now: TestDate.base
        )
        // 只有冰箱（已逾期）与调味品（今天到期）需要提醒
        XCTAssertEqual(Set(pending.map { $0.kind }), Set([.fridge, .seasoning]))
        XCTAssertTrue(pending.allSatisfy { $0.daysLeft <= 1 })
    }

    /// 存量统计：只数「拥有」的厨房物品
    func testCountsOnlyCountOwnedKitchenItems() {
        let foods = [FoodItem(name: "鸡蛋"), FoodItem(name: "番茄")]
        let kitchen = [
            KitchenItem(name: "炒锅", kind: .cookware, isOwned: true),
            KitchenItem(name: "蒸锅", kind: .cookware, isOwned: false),
            KitchenItem(name: "盐", kind: .seasoning, isOwned: true),
            KitchenItem(name: "大米", kind: .staple, isOwned: true),
            KitchenItem(name: "面条", kind: .staple, isOwned: false)
        ]

        let counts = InventoryEngine.counts(foodItems: foods, kitchenItems: kitchen)

        XCTAssertEqual(counts[.fridge], 2)
        XCTAssertEqual(counts[.cookware], 1)
        XCTAssertEqual(counts[.seasoning], 1)
        XCTAssertEqual(counts[.staple], 1)
    }

    // MARK: - 盘点落地

    /// 冰箱类盘点：标记「没了」的条目被真正删除，其余保留
    func testCheckinRemovesOnlyMarkedFoodItems() throws {
        let keep = FoodItem(name: "番茄")
        let remove = FoodItem(name: "鸡蛋")
        env.context.insert(keep)
        env.context.insert(remove)
        let removeID = remove.uuid

        let outcome = CheckinOutcome(kind: .fridge, removedItemIDs: [removeID])
        let removed = CheckinApplier.apply(
            outcome: outcome,
            foodItems: [keep, remove],
            kitchenItems: [],
            modelContext: env.context
        )
        try env.context.save()

        XCTAssertEqual(removed, 1)
        XCTAssertEqual(try env.context.fetch(FetchDescriptor<FoodItem>()).count, 1)
    }

    /// 厨房物品盘点：标记「没了」只置为未拥有，不删除（保留历史）
    func testCheckinMarksKitchenItemsAsNotOwned() throws {
        let tool = KitchenItem(name: "炒锅", kind: .cookware, isOwned: true)
        env.context.insert(tool)
        let toolID = tool.uuid

        let outcome = CheckinOutcome(kind: .cookware, removedItemIDs: [toolID])
        let removed = CheckinApplier.apply(
            outcome: outcome,
            foodItems: [],
            kitchenItems: [tool],
            modelContext: env.context
        )
        try env.context.save()

        XCTAssertEqual(removed, 1)
        XCTAssertFalse(tool.isOwned)
        XCTAssertEqual(try env.context.fetch(FetchDescriptor<KitchenItem>()).count, 1)
    }

    /// 「确认无更新」：只推进盘点时间，不动任何条目
    func testConfirmNoChangeOnlyAdvancesTimestamp() throws {
        let food = FoodItem(name: "鸡蛋")
        env.context.insert(food)

        let record = CheckinApplier.confirmNoChange(
            kind: .fridge,
            currentCount: 7,
            checkins: [:],
            modelContext: env.context
        )

        XCTAssertEqual(record.kind, .fridge)
        XCTAssertEqual(record.lastCount, 7)
        XCTAssertEqual(try env.context.fetch(FetchDescriptor<FoodItem>()).count, 1)
        XCTAssertEqual(try env.context.fetch(FetchDescriptor<InventoryCheckin>()).count, 1)
    }

    /// 重复确认：更新同一条记录，而不是新建
    func testConfirmNoChangeUpdatesExistingRecord() throws {
        let existing = InventoryCheckin(kind: .fridge, lastCheckedAt: TestDate.daysAgo(30), lastCount: 2)
        env.context.insert(existing)

        let record = CheckinApplier.confirmNoChange(
            kind: .fridge,
            currentCount: 5,
            checkins: [.fridge: existing],
            modelContext: env.context
        )

        XCTAssertEqual(record.uuid, existing.uuid)
        XCTAssertEqual(record.lastCount, 5)
        XCTAssertEqual(try env.context.fetch(FetchDescriptor<InventoryCheckin>()).count, 1)
    }
}
