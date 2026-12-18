import Foundation
import SwiftData

// MARK: - 周期盘点引擎

/// 盘点提醒的状态
enum InventoryStatus: String {
    case overdue   // 已逾期
    case today     // 今天到期
    case soon      // 明天到期
    case ok        // 周期内

    var displayText: String {
        switch self {
        case .overdue: return "已逾期"
        case .today: return "今天"
        case .soon: return "明天"
        case .ok: return "周期内"
        }
    }
}

/// 单类物品的提醒快照
struct InventoryReminder: Identifiable {
    let kind: InventoryKind
    let cycleDays: Int
    let lastCheckedAt: Date
    let nextDueAt: Date
    let daysLeft: Int
    let currentCount: Int
    let lastCount: Int

    var id: String { kind.rawValue }

    var status: InventoryStatus {
        if daysLeft < 0 { return .overdue }
        if daysLeft == 0 { return .today }
        if daysLeft == 1 { return .soon }
        return .ok
    }

    /// 是否需要主动提醒（到期或 1 天内到期）
    var needsAttention: Bool { daysLeft <= 1 }

    /// 盘点后存量发生变化 → 上次盘点结果可能已过时
    var hasDrift: Bool { currentCount != lastCount }

    var daysLeftText: String {
        if daysLeft < 0 { return "已逾期 \(abs(daysLeft)) 天" }
        if daysLeft == 0 { return "今天到期" }
        if daysLeft == 1 { return "明天到期" }
        return "\(daysLeft) 天后"
    }
}

/// 盘点引擎：纯函数，输入当前数据快照，输出提醒列表。
/// 与 Demo 版的 `reminderOf` / `allReminders` 是同一套算法。
enum InventoryEngine {

    static var secondsPerDay: TimeInterval { 86_400 }

    /// 计算某类物品的提醒
    static func reminder(
        kind: InventoryKind,
        profile: HouseholdProfile,
        checkin: InventoryCheckin?,
        currentCount: Int,
        now: Date = Date()
    ) -> InventoryReminder {
        let cycle = profile.cycleDays(for: kind)
        let last = checkin?.lastCheckedAt ?? now
        let next = Calendar.current.date(byAdding: .day, value: cycle, to: last) ?? last
        let daysLeft = Calendar.current.dateComponents([.day], from: now, to: next).day ?? 0
        return InventoryReminder(
            kind: kind,
            cycleDays: cycle,
            lastCheckedAt: last,
            nextDueAt: next,
            daysLeft: daysLeft,
            currentCount: currentCount,
            lastCount: checkin?.lastCount ?? currentCount
        )
    }

    /// 全部类别的提醒，按紧急度排序（最紧急在前）
    static func allReminders(
        profile: HouseholdProfile,
        checkins: [InventoryKind: InventoryCheckin],
        counts: [InventoryKind: Int],
        now: Date = Date()
    ) -> [InventoryReminder] {
        InventoryKind.allCases
            .map { kind in
                reminder(
                    kind: kind,
                    profile: profile,
                    checkin: checkins[kind],
                    currentCount: counts[kind] ?? 0,
                    now: now
                )
            }
            .sorted { $0.daysLeft < $1.daysLeft }
    }

    /// 需要主动提醒的类别
    static func pendingReminders(
        profile: HouseholdProfile,
        checkins: [InventoryKind: InventoryCheckin],
        counts: [InventoryKind: Int],
        now: Date = Date()
    ) -> [InventoryReminder] {
        allReminders(profile: profile, checkins: checkins, counts: counts, now: now)
            .filter { $0.needsAttention }
    }

    /// 各类别的当前存量
    static func counts(
        foodItems: [FoodItem],
        kitchenItems: [KitchenItem]
    ) -> [InventoryKind: Int] {
        [
            .fridge: foodItems.count,
            .seasoning: kitchenItems.filter { $0.kind == .seasoning && $0.isOwned }.count,
            .staple: kitchenItems.filter { $0.kind == .staple && $0.isOwned }.count,
            .cookware: kitchenItems.filter { $0.kind == .cookware && $0.isOwned }.count
        ]
    }
}

// MARK: - 盘点结果的落地

/// 一次盘点操作的输入
struct CheckinOutcome {
    var kind: InventoryKind
    /// 被用户标记为「已经没了」的条目 ID
    var removedItemIDs: Set<UUID>
}

enum CheckinApplier {
    /// 应用盘点结果：删除被标记为没了的条目，返回被删除的数量
    @discardableResult
    static func apply(
        outcome: CheckinOutcome,
        foodItems: [FoodItem],
        kitchenItems: [KitchenItem],
        modelContext: ModelContext
    ) -> Int {
        var removed = 0
        switch outcome.kind {
        case .fridge:
            for item in foodItems where outcome.removedItemIDs.contains(item.uuid) {
                modelContext.delete(item)
                removed += 1
            }
        case .seasoning, .staple, .cookware:
            // KitchenItemKind 与 InventoryKind 的 rawValue 一致（cookware/seasoning/staple）
            for item in kitchenItems
            where item.kind.rawValue == outcome.kind.rawValue
                && outcome.removedItemIDs.contains(item.uuid) {
                item.isOwned = false
                item.updatedAt = Date()
                removed += 1
            }
        }
        return removed
    }

    /// 快速确认「无更新」：只推进盘点时间，不改动任何条目
    static func confirmNoChange(
        kind: InventoryKind,
        currentCount: Int,
        checkins: [InventoryKind: InventoryCheckin],
        modelContext: ModelContext
    ) -> InventoryCheckin {
        let record = checkins[kind] ?? InventoryCheckin(kind: kind)
        record.lastCheckedAt = Date()
        record.lastCount = currentCount
        if checkins[kind] == nil {
            modelContext.insert(record)
        }
        return record
    }
}
