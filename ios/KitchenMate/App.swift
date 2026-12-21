import SwiftUI
import SwiftData

// MARK: - App 入口

@main
struct KitchenMateApp: App {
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
        // 数据库文件名带 schema 版本。模型结构变化（新增门型/门轴/间室类型）后
        // 换用新文件，避免覆盖安装旧版时 SwiftData 自动迁移失败导致启动闪退。
        // 旧文件保留不删，仅不再读取；Demo 阶段以稳定启动优先。
        let storeURL = URL.documentsDirectory.appending(path: "kitchenmate-v2.store")
        let configuration = ModelConfiguration(
            schema: schema,
            url: storeURL,
            cloudKitDatabase: .none
        )
        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            // 新库仍失败时降级为内存存储，保证 App 至少能打开（不持久化）
            let fallback = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            // swiftlint:disable:next force_try
            return try! ModelContainer(for: schema, configurations: [fallback])
        }
    }()

    var body: some Scene {
        WindowGroup {
            RootView()
                .modelContainer(modelContainer)
        }
    }
}

// MARK: - 根视图

struct RootView: View {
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

    /// 构造业务 Store。纯本地运行：数据只存 SwiftData，不联网、不同步。
    private func bootstrap() {
        // 首次启动注入内置菜谱与演示数据
        SeedData.installIfNeeded(context: modelContext)

        let kitchenStore = KitchenStore(modelContext: modelContext)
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
        // 全局建模/相机入口：统一挂载，避免子视图 dismiss 后无法弹出
        .sheet(isPresented: $store.showingManualEditor) {
            ManualModelEditor()
        }
        .sheet(item: $store.editingTemperatureFor) { comp in
            TemperatureEditSheet(compartment: comp)
        }
        .sheet(item: $store.editingKitchenItem) { item in
            KitchenItemEditorSheet(item: item)
        }
        .sheet(isPresented: $store.showingConsume) {
            ConsumeSheet()
        }
        // 全屏图片放大：点任意处关闭
        .fullScreenCover(item: Binding(
            get: { store.zoomedImage.map { IdentifiedImage(image: $0) } },
            set: { if $0 == nil { store.zoomedImage = nil } }
        )) { identified in
            ImageZoomView(image: identified.image)
        }
        .fullScreenCover(isPresented: $store.showingCameraGuide) {
            CameraGuideView()
        }
        .fullScreenCover(isPresented: $store.showingCameraModeling) {
            CameraCaptureView()
        }
        // 全局轻提示
        .overlay(alignment: .top) {
            if let msg = store.toastMessage {
                ToastView(message: msg)
                    .padding(.top, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .animation(.easeOut(duration: 0.2), value: store.toastMessage)
                    .task {
                        try? await Task.sleep(nanoseconds: 2_200_000_000)
                        if store.toastMessage == msg { store.toastMessage = nil }
                    }
            }
        }
    }
}

// MARK: - 全局轻提示视图

struct ToastView: View {
    let message: String
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(.white)
            Text(message)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Capsule().fill(Color.black.opacity(0.82)))
    }
}
