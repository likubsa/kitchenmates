import Foundation
import UserNotifications

/// 本地通知服务：在盘点周期到期时推送提醒。
///
/// 设计要点：
/// 1. **纯本地触发**，不依赖服务端推送 —— 离线也能提醒，这是「离线优先」原则的延伸
/// 2. 每类物品单独排一条通知，用户可分别关闭
/// 3. 用户点通知进入 App → 直接跳到对应盘点页
@MainActor
final class NotificationService: ObservableObject {

    static let shared = NotificationService()

    @Published private(set) var isAuthorized: Bool = false
    @Published private(set) var pendingCount: Int = 0

    private let center = UNUserNotificationCenter.current()

    private init() {}

    // MARK: - 权限

    func requestAuthorization() async {
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            isAuthorized = granted
        } catch {
            isAuthorized = false
        }
        await refreshPendingCount()
    }

    func refreshPendingCount() async {
        let requests = await center.pendingNotificationRequests()
        pendingCount = requests.count
    }

    // MARK: - 排程

    /// 为一类物品重排盘点提醒
    ///
    /// - 参数 kind: 物品类别
    /// - 参数 nextDueAt: 下次到期时间
    /// - 参数 cycleDays: 周期长度（用于标题文案）
    func scheduleReminder(
        kind: InventoryKind,
        nextDueAt: Date,
        cycleDays: Int
    ) async {
        guard isAuthorized else { return }

        let identifier = Self.identifier(for: kind)
        center.removePendingNotificationRequests(withIdentifiers: [identifier])

        let content = UNMutableNotificationContent()
        content.title = "该盘点\(kind.displayName)了"
        content.body = "上次更新已过去 \(cycleDays) 天，快速确认一下有没有变化。"
        content.sound = .default
        content.userInfo = ["inventoryKind": kind.rawValue]
        content.threadIdentifier = "inventory-checkin"

        // 在到期当天 9:00 提醒；若该时刻已过，则安排在下一分钟的近似位置
        var components = Calendar.current.dateComponents([.year, .month, .day], from: nextDueAt)
        components.hour = 9
        components.minute = 0

        let triggerDate = Calendar.current.date(from: components) ?? nextDueAt
        let fireDate = triggerDate > Date() ? triggerDate : Date().addingTimeInterval(60)

        let trigger = UNCalendarNotificationTrigger(
            dateMatching: Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate),
            repeats: false
        )

        do {
            try await center.add(UNNotificationRequest(identifier: identifier, content: content, trigger: trigger))
        } catch {
            // 排程失败不应影响主流程
        }
        await refreshPendingCount()
    }

    /// 取消某类物品的提醒
    func cancelReminder(kind: InventoryKind) async {
        center.removePendingNotificationRequests(withIdentifiers: [Self.identifier(for: kind)])
        await refreshPendingCount()
    }

    /// 取消全部盘点提醒
    func cancelAllReminders() async {
        center.removePendingNotificationRequests(withIdentifiers: InventoryKind.allCases.map { Self.identifier(for: $0) })
        await refreshPendingCount()
    }

    static func identifier(for kind: InventoryKind) -> String {
        "inventory.checkin.\(kind.rawValue)"
    }

    /// 从通知 userInfo 解析出类别
    static func kind(from userInfo: [AnyHashable: Any]) -> InventoryKind? {
        guard let raw = userInfo["inventoryKind"] as? String else { return nil }
        return InventoryKind(rawValue: raw)
    }
}
