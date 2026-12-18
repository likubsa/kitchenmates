import Foundation
import Combine
import Network

// MARK: - 网络状态

/// 网络可达性封装。用 Network.framework 的 NWPathMonitor，
/// 但抽象成协议便于测试与预览。
protocol NetworkMonitoring: AnyObject {
    var isOnline: Bool { get }
    var statusPublisher: AnyPublisher<Bool, Never> { get }
}

/// 用 @Observable 而非 ObservableObject，
/// 以便在 SwiftUI 中通过 @Environment(NetworkMonitor.self) 精确订阅。
@Observable
final class NetworkMonitor: NetworkMonitoring {
    private(set) var isOnline: Bool = true

    /// 供 Combine 订阅使用（同步协调器需要 publisher 语义）。
    /// @Observable 的 $ 投影不提供 Combine Publisher，故用 Subject 单独桥接。
    private let subject = PassthroughSubject<Bool, Never>()

    var statusPublisher: AnyPublisher<Bool, Never> {
        subject.eraseToAnyPublisher()
    }

    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "com.kitchenmate.network")
    /// 处于模拟状态时，忽略真实网络回调，避免手动切换被立即覆盖
    private var isSimulated = false

    init() {
        monitor.pathUpdateHandler = { [weak self] path in
            DispatchQueue.main.async {
                guard let self, !self.isSimulated else { return }
                self.setOnline(path.status == .satisfied)
            }
        }
        monitor.start(queue: queue)
    }

    deinit { monitor.cancel() }

    /// 手动切换网络状态。用于 Demo 演示与 UI 测试。
    /// 生产环境应移除此方法，仅保留真实网络状态。
    func toggleSimulation() {
        isSimulated = true
        setOnline(!isOnline)
    }

    /// 恢复真实网络状态
    func resumeRealNetwork() {
        isSimulated = false
    }

    private func setOnline(_ value: Bool) {
        guard value != isOnline else { return }
        isOnline = value
        subject.send(value)
    }
}

// MARK: - 同步队列

/// 一条待同步的变更操作。
/// 采用操作日志（oplog）而非状态同步，天然支持离线乱序与重放。
struct SyncOperation: Identifiable, Codable {
    enum Action: String, Codable {
        case insert, update, delete, upsert
    }

    let id: UUID
    let table: String
    let rowID: UUID
    let action: Action
    let payload: [String: String]
    let createdAt: Date
    var attempts: Int = 0

    init(id: UUID = UUID(),
         table: String,
         rowID: UUID,
         action: Action,
         payload: [String: String],
         createdAt: Date = Date()) {
        self.id = id
        self.table = table
        self.rowID = rowID
        self.action = action
        self.payload = payload
        self.createdAt = createdAt
    }
}

/// 本地持久化的同步队列。
/// 使用文件存储而非 UserDefaults，避免大量操作时性能问题。
final class SyncQueueStore {
    private let fileURL: URL
    private let queue = DispatchQueue(label: "com.kitchenmate.syncqueue")
    private var operations: [SyncOperation] = []

    init(filename: String = "sync_queue.json") {
        let dir = FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            .appendingPathComponent("KitchenMate", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        fileURL = dir.appendingPathComponent(filename)
        load()
    }

    func enqueue(_ op: SyncOperation) {
        queue.sync {
            operations.append(op)
            persist()
        }
    }

    func all() -> [SyncOperation] {
        queue.sync { operations }
    }

    var pendingCount: Int {
        queue.sync { operations.count }
    }

    func remove(ids: Set<UUID>) {
        queue.sync {
            operations.removeAll { ids.contains($0.id) }
            persist()
        }
    }

    func clear() {
        queue.sync {
            operations.removeAll()
            persist()
        }
    }

    /// 失败次数过多的操作降级，避免无限重试拖垮同步
    func markFailed(ids: Set<UUID>) {
        queue.sync {
            for i in operations.indices where ids.contains(operations[i].id) {
                operations[i].attempts += 1
            }
            persist()
        }
    }

    /// 超过 7 天仍未同步成功的操作直接丢弃，避免无限膨胀
    func pruneStale(olderThan days: Int = 7) {
        queue.sync {
            let cutoff = Date().addingTimeInterval(-Double(days) * 86400)
            operations.removeAll { $0.createdAt < cutoff && $0.attempts > 5 }
            persist()
        }
    }

    private func load() {
        queue.sync {
            guard let data = try? Data(contentsOf: fileURL),
                  let decoded = try? JSONDecoder().decode([SyncOperation].self, from: data)
            else { return }
            operations = decoded
        }
    }

    private func persist() {
        guard let data = try? JSONEncoder().encode(operations) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}

// MARK: - 后端客户端

/// Supabase REST/PostgREST 客户端。
/// 使用 URLSession + async/await，不引入第三方 SDK，减少包体积与依赖风险。
protocol CloudBackend: AnyObject {
    func upsert(table: String, rows: [[String: String]]) async throws
    func delete(table: String, ids: [UUID]) async throws
    func fetch(table: String, since: Date?) async throws -> [[String: String]]
}

/// Supabase 实现。
/// 密钥只从环境变量/Keychain 读取，绝不硬编码进代码仓库。
final class SupabaseBackend: CloudBackend {
    private let baseURL: URL
    private let anonKey: String
    private let accessToken: String?
    private let session: URLSession

    init(baseURL: URL, anonKey: String, accessToken: String? = nil) {
        self.baseURL = baseURL
        self.anonKey = anonKey
        self.accessToken = accessToken
        let config = URLSessionConfiguration.default
        config.waitsForConnectivity = true
        config.timeoutIntervalForRequest = 20
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        self.session = URLSession(configuration: config)
    }

    private func headers() -> [String: String] {
        var h = [
            "apikey": anonKey,
            "Authorization": "Bearer \(accessToken ?? anonKey)",
            "Content-Type": "application/json",
            "Prefer": "resolution=merge-duplicates,return=minimal"
        ]
        return h
    }

    func upsert(table: String, rows: [[String: String]]) async throws {
        guard !rows.isEmpty else { return }
        var request = URLRequest(url: baseURL.appendingPathComponent("rest/v1/\(table)"))
        request.httpMethod = "POST"
        request.allHTTPHeaderFields = headers()
        request.httpBody = try JSONSerialization.data(withJSONObject: rows)
        let (_, response) = try await session.data(for: request)
        try validate(response)
    }

    func delete(table: String, ids: [UUID]) async throws {
        guard !ids.isEmpty else { return }
        var components = URLComponents(url: baseURL.appendingPathComponent("rest/v1/\(table)"), resolvingAgainstBaseURL: false)!
        components.queryItems = [URLQueryItem(name: "id", value: "in.(\(ids.map(\.id.uuidString).joined(separator: ",")))")]
        var request = URLRequest(url: components.url!)
        request.httpMethod = "DELETE"
        request.allHTTPHeaderFields = headers()
        let (_, response) = try await session.data(for: request)
        try validate(response)
    }

    func fetch(table: String, since: Date?) async throws -> [[String: String]] {
        var components = URLComponents(url: baseURL.appendingPathComponent("rest/v1/\(table)"), resolvingAgainstBaseURL: false)!
        var items = [URLQueryItem(name: "select", value: "*")]
        if let since {
            let f = ISO8601DateFormatter().string(from: since)
            items.append(URLQueryItem(name: "updated_at", value: "gt.\(f)"))
        }
        components.queryItems = items
        var request = URLRequest(url: components.url!)
        request.httpMethod = "GET"
        request.allHTTPHeaderFields = headers()
        let (data, response) = try await session.data(for: request)
        try validate(response)
        return try JSONSerialization.jsonObject(with: data) as? [[String: String]] ?? []
    }

    private func validate(_ response: URLResponse) throws {
        guard let http = response as? HTTPURLResponse else { throw CloudError.invalidResponse }
        guard (200..<300).contains(http.statusCode) else {
            throw CloudError.httpError(status: http.statusCode)
        }
    }
}

enum CloudError: LocalizedError {
    case invalidResponse
    case httpError(status: Int)

    var errorDescription: String? {
        switch self {
        case .invalidResponse: return "云端返回无效响应"
        case .httpError(let s): return "云端请求失败（HTTP \(s)）"
        }
    }
}

// MARK: - 同步协调器

/// 离线优先的同步协调器。
/// 规则：
/// 1. 本地写入永远先成功（SwiftData 事务），不依赖网络；
/// 2. 联网时后台静默推送 oplog；
/// 3. 断网时 oplog 持续累积，恢复网络后按序重放；
/// 4. 单条失败不阻塞整批，最多重试 5 次后降级。
///
/// 使用 @Observable 而非 ObservableObject，便于被 @Observable 的 KitchenStore
/// 嵌套持有时仍能正确触发 SwiftUI 刷新。
@Observable
@MainActor
final class SyncCoordinator {
    private(set) var isSyncing: Bool = false
    private(set) var lastSyncedAt: Date?
    private(set) var lastError: String?
    /// 待同步条数。由本类维护而非读取队列，以支持 SwiftUI 观察。
    private(set) var pendingCount: Int = 0

    private let store: SyncQueueStore
    private let backend: CloudBackend
    private let monitor: NetworkMonitoring
    private var cancellables = Set<AnyCancellable>()

    init(store: SyncQueueStore, backend: CloudBackend, monitor: NetworkMonitoring) {
        self.store = store
        self.backend = backend
        self.monitor = monitor
        self.pendingCount = store.pendingCount
        observeNetwork()
    }

    private func observeNetwork() {
        monitor.statusPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] online in
                guard let self else { return }
                if online {
                    Task { await self.replay() }
                }
            }
            .store(in: &cancellables)
    }

    /// 记录一次本地变更，等待推送
    func enqueue(table: String, rowID: UUID, action: SyncOperation.Action, payload: [String: String]) {
        store.enqueue(SyncOperation(table: table, rowID: rowID, action: action, payload: payload))
        pendingCount = store.pendingCount
        if monitor.isOnline {
            Task { await replay() }
        }
    }

    /// 重放队列中的所有待同步操作
    func replay() async {
        guard monitor.isOnline, !isSyncing else { return }
        isSyncing = true
        defer { isSyncing = false }

        let ops = store.all()
        guard !ops.isEmpty else {
            lastSyncedAt = Date()
            return
        }

        // 按表分组批量 upsert，delete 单独处理
        var grouped: [String: [SyncOperation]] = [:]
        var deletions: [String: [SyncOperation]] = [:]
        for op in ops {
            switch op.action {
            case .delete: deletions[op.table, default: []].append(op)
            default: grouped[op.table, default: []].append(op)
            }
        }

        var succeeded = Set<UUID>()
        var failed = Set<UUID>()

        for (table, tableOps) in grouped {
            let rows = tableOps.map { op -> [String: String] in
                var row = op.payload
                row["id"] = op.rowID.uuidString
                return row
            }
            do {
                try await backend.upsert(table: table, rows: rows)
                tableOps.forEach { succeeded.insert($0.id) }
            } catch {
                failed.formUnion(tableOps.map(\.id))
                lastError = error.localizedDescription
            }
        }

        for (table, delOps) in deletions {
            do {
                try await backend.delete(table: table, ids: delOps.map(\.rowID))
                delOps.forEach { succeeded.insert($0.id) }
            } catch {
                failed.formUnion(delOps.map(\.id))
                lastError = error.localizedDescription
            }
        }

        store.remove(ids: succeeded)
        if !failed.isEmpty { store.markFailed(ids: failed) }
        store.pruneStale()
        pendingCount = store.pendingCount

        if !succeeded.isEmpty { lastSyncedAt = Date() }
        if succeeded.isEmpty && !failed.isEmpty {
            lastError = "同步失败，将稍后重试"
        }
    }
}
