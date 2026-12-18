import SwiftUI
import SwiftData

// MARK: - App 入口

@main
struct KitchenMateApp: App {
    @State private var networkMonitor = NetworkMonitor()

    /// ModelContainer 在 App 级创建并注入，保证整个应用共享同一份持久层。
    private let modelContainer: ModelContainer = {
        let schema = Schema([
            FridgeCompartment.self,
            Shelf.self,
            FoodItem.self,
            KitchenItem.self,
            Recipe.self,
            RecipeIngredient.self,
            RecipeTool.self,
            RecipeStep.self,
            FridgeDoor.self,
            HouseholdProfile.self,
            InventoryCheckin.self
        ])
        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false,
            cloudKitDatabase: .none
        )
        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            // 持久层初始化失败时降级为内存存储，保证 App 仍可运行
            let fallback = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            // swiftlint:disable:next force_try
            return try! ModelContainer(for: schema, configurations: [fallback])
        }
    }()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(networkMonitor)
                .modelContainer(modelContainer)
        }
    }
}

// MARK: - 根视图

struct RootView: View {
    @Environment(NetworkMonitor.self) private var network
    @Environment(\.modelContext) private var modelContext
    @State private var store: KitchenStore?

    var body: some View {
        Group {
            if let store {
                MainTabView()
                    .environment(store)
            } else {
                ProgressView()
                    .task { bootstrap() }
            }
        }
    }

    /// 构造依赖图：网络 → 后端 → 同步协调器 → 业务 Store
    private func bootstrap() {
        // 首次启动注入演示数据
        SeedData.installIfNeeded(context: modelContext)

        let backend = SupabaseBackend(
            baseURL: URL(string: AppConfig.supabaseURL) ?? URL(string: "https://placeholder.supabase.co")!,
            anonKey: AppConfig.supabaseAnonKey
        )
        let syncCoordinator = SyncCoordinator(
            store: SyncQueueStore(),
            backend: backend,
            monitor: network
        )
        let kitchenStore = KitchenStore(modelContext: modelContext, sync: syncCoordinator)
        store = kitchenStore

        // 周期盘点提醒：申请通知权限并排程本地通知。
        // 纯本地触发，不依赖服务端 —— 离线也能准时提醒。
        Task { @MainActor in
            await NotificationService.shared.requestAuthorization()
            await kitchenStore.rescheduleAllNotifications()
        }
    }
}

// MARK: - 主 Tab

struct MainTabView: View {
    @Environment(KitchenStore.self) private var store

    var body: some View {
        @Bindable var store = store

        TabView(selection: $store.selectedTab) {
            NavigationStack {
                FridgeView()
            }
            .tabItem { Label(AppTab.fridge.title, systemImage: AppTab.fridge.icon) }
            .tag(AppTab.fridge)

            NavigationStack {
                KitchenView()
            }
            .tabItem { Label(AppTab.kitchen.title, systemImage: AppTab.kitchen.icon) }
            .tag(AppTab.kitchen)

            NavigationStack {
                DiscoverView()
            }
            .tabItem { Label(AppTab.discover.title, systemImage: AppTab.discover.icon) }
            .tag(AppTab.discover)

            NavigationStack {
                MeView()
            }
            .tabItem { Label(AppTab.me.title, systemImage: AppTab.me.icon) }
            .tag(AppTab.me)
        }
        .tint(Theme.accent)
    }
}

// MARK: - 配置

enum AppConfig {
    /// Supabase 项目地址与匿名 key 从 Info.plist 读取（由构建脚本注入环境变量），
    /// 不在源码中硬编码敏感值。
    static var supabaseURL: String {
        Bundle.main.object(forInfoDictionaryKey: "SUPABASE_URL") as? String ?? ""
    }
    static var supabaseAnonKey: String {
        Bundle.main.object(forInfoDictionaryKey: "SUPABASE_ANON_KEY") as? String ?? ""
    }
}
