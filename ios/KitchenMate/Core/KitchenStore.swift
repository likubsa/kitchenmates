import Foundation
import SwiftData
import UIKit

// MARK: - 筛选

// 带关联值（.category）的枚举无法自动合成 CaseIterable；
// 筛选标签由 DiscoverView.filters 显式提供，不需要 allCases。
enum RecipeFilter: Hashable, Identifiable {
    case all
    case category(RecipeCategory)
    case readyOnly
    case almostReady

    var id: String {
        switch self {
        case .all: return "all"
        case .category(let c): return c.rawValue
        case .readyOnly: return "ready"
        case .almostReady: return "almost"
        }
    }

    var title: String {
        switch self {
        case .all: return "全部"
        case .category(let c): return c.displayName
        case .readyOnly: return "现在能做"
        case .almostReady: return "差一点"
        }
    }

    /// UI 层筛选枚举 → 推荐引擎筛选枚举（两者 case 一一对应）
    var engineFilter: RecommendationEngine.Filter {
        switch self {
        case .all: return .all
        case .category(let c): return .category(c)
        case .readyOnly: return .readyOnly
        case .almostReady: return .almostReady
        }
    }
}

// MARK: - 厨房清单分类

enum KitchenSection: String, CaseIterable, Identifiable {
    case cookware, seasoning, staple

    var id: String { rawValue }
    var title: String {
        switch self {
        case .cookware: return "厨具"
        case .seasoning: return "调味品"
        case .staple: return "常备食材"
        }
    }
    var kind: KitchenItemKind {
        switch self {
        case .cookware: return .cookware
        case .seasoning: return .seasoning
        case .staple: return .staple
        }
    }
}

// MARK: - 主 Store

/// 全局状态容器。使用 @Observable（iOS 17+）而非 ObservableObject，
/// 减少视图刷新开销。
@Observable
@MainActor
final class KitchenStore {

    // MARK: 数据源
    private(set) var foodItems: [FoodItem] = []
    private(set) var kitchenItems: [KitchenItem] = []
    private(set) var recipes: [Recipe] = []
    private(set) var compartments: [FridgeCompartment] = []
    /// 家庭画像（人数 + 做饭频率），单例记录。
    /// 给默认值使所有存储属性在 init 调用 reload() 前完成初始化，真实值随后由 reload() 载入。
    private(set) var household: HouseholdProfile = HouseholdProfile()
    /// 各类物品的盘点记录
    private(set) var checkins: [InventoryKind: InventoryCheckin] = [:]

    // MARK: UI 状态
    var selectedTab: AppTab = .fridge
    var recipeFilter: RecipeFilter = .all
    var kitchenSection: KitchenSection = .cookware
    /// 正在编辑的食材（非 nil 表示打开编辑弹窗）
    var showingItemEditor: FoodItem?
    /// 正在向哪一层添加食材
    var showingAddItemTo: Shelf?
    var showingRecipeEditor: Recipe?
    var showingModelSheet = false
    var showingRecognitionResult = false
    /// 正在盘点哪一类物品（nil 表示未打开盘点页）
    var showingCheckin: InventoryKind?
    /// 正在为哪个厨具更换实物图片
    var showingImagePickerFor: KitchenItem?
    /// 发现页搜索词（多关键词空格分隔，模糊匹配）
    var searchText: String = ""
    /// 全局轻提示（添加成功、保质期已更新等）
    var toastMessage: String?
    /// 手动建模编辑器是否呈现
    var showingManualEditor = false
    /// 拍照建模是否呈现（相机全屏）
    var showingCameraModeling = false
    /// 拍摄指导页是否呈现
    var showingCameraGuide = false
    /// 温度设置针对的分区
    var editingTemperatureFor: FridgeCompartment?
    /// 保质期编辑针对的厨房物品
    var editingExpiryFor: KitchenItem?

    // MARK: 依赖
    let engine = RecommendationEngine()
    let recognition = FridgeRecognitionService()
    let imageStore = ImageStore.shared
    private let modelContext: ModelContext

    // MARK: 初始化

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
        reload()
    }

    // MARK: - 数据加载

    /// 从 SwiftData 重新载入内存态。
    /// 每次写操作后调用，保证内存与持久层一致。
    func reload() {
        let itemFetch = FetchDescriptor<FoodItem>(sortBy: [SortDescriptor(\.name)])
        let kitFetch = FetchDescriptor<KitchenItem>(sortBy: [SortDescriptor(\.name)])
        let recipeFetch = FetchDescriptor<Recipe>(sortBy: [SortDescriptor(\.name)])
        let compFetch = FetchDescriptor<FridgeCompartment>(sortBy: [SortDescriptor(\.sortOrder)])
        let profileFetch = FetchDescriptor<HouseholdProfile>()
        let checkinFetch = FetchDescriptor<InventoryCheckin>()

        foodItems = (try? modelContext.fetch(itemFetch)) ?? []
        kitchenItems = (try? modelContext.fetch(kitFetch)) ?? []
        recipes = (try? modelContext.fetch(recipeFetch)) ?? []
        compartments = (try? modelContext.fetch(compFetch)) ?? []

        // 家庭画像：不存在则创建默认值
        if let stored = try? modelContext.fetch(profileFetch).first {
            household = stored
        } else {
            let profile = HouseholdProfile()
            modelContext.insert(profile)
            household = profile
        }

        // 盘点记录
        let records = (try? modelContext.fetch(checkinFetch)) ?? []
        checkins = Dictionary(uniqueKeysWithValues: records.map { ($0.kind, $0) })
    }

    // MARK: - 周期盘点提醒

    /// 各类物品的当前存量
    var inventoryCounts: [InventoryKind: Int] {
        InventoryEngine.counts(foodItems: foodItems, kitchenItems: kitchenItems)
    }

    /// 全部提醒，按紧急度排序
    var reminders: [InventoryReminder] {
        InventoryEngine.allReminders(
            profile: household,
            checkins: checkins,
            counts: inventoryCounts
        )
    }

    /// 需要主动提醒的类别
    var pendingReminders: [InventoryReminder] {
        reminders.filter { $0.needsAttention }
    }

    /// 更新家庭画像，周期随之重算并重排本地通知
    func updateHousehold(memberCount: Int, frequency: CookFrequency) {
        household.memberCount = min(max(memberCount, 1), 6)
        household.cookFrequency = frequency
        household.updatedAt = Date()
        save()
        Task { await rescheduleAllNotifications() }
    }

    /// 快速确认「无更新」：只推进盘点时间，不改动任何条目
    func confirmNoChange(kind: InventoryKind) {
        let count = inventoryCounts[kind] ?? 0
        let record = CheckinApplier.confirmNoChange(
            kind: kind,
            currentCount: count,
            checkins: checkins,
            modelContext: modelContext
        )
        checkins[kind] = record
        save()
        Task { await rescheduleNotification(for: kind) }
    }

    /// 完成盘点：移除被标记为「已经没了」的条目，并推进盘点时间
    func completeCheckin(kind: InventoryKind, removedItemIDs: Set<UUID>) {
        let outcome = CheckinOutcome(kind: kind, removedItemIDs: removedItemIDs)
        CheckinApplier.apply(outcome: outcome,
                             foodItems: foodItems,
                             kitchenItems: kitchenItems,
                             modelContext: modelContext)
        let count = inventoryCounts[kind] ?? 0
        let record = CheckinApplier.confirmNoChange(
            kind: kind,
            currentCount: count,
            checkins: checkins,
            modelContext: modelContext
        )
        checkins[kind] = record
        save()
        reload()
        Task { await rescheduleNotification(for: kind) }
    }

    /// 某类物品当前的盘点条目（供盘点页逐项核对）
    func checkinEntries(for kind: InventoryKind) -> [CheckinEntry] {
        switch kind {
        case .fridge:
            return foodItems.map { item in
                CheckinEntry(
                    id: item.uuid,
                    name: item.name,
                    location: item.shelf?.compartment.map { comp in
                        item.shelf?.isDoorSlot == true
                            ? "\(comp.name) · \(item.shelf?.door?.name ?? "") · \(item.shelf?.name ?? "")"
                            : "\(comp.name) · \(item.shelf?.name ?? "")"
                    } ?? "未知位置",
                    warning: item.remainingDays < 0 ? "已过期" : (item.remainingDays <= 2 ? "临期 \(item.remainingDays) 天" : nil),
                    imagePath: nil
                )
            }
        case .seasoning, .staple, .cookware:
            let target: KitchenItemKind = kind == .seasoning ? .seasoning : (kind == .staple ? .staple : .cookware)
            return kitchenItems.filter { $0.kind == target }.map { item in
                let expiryWarning: String? = item.isExpired
                    ? "已过期 \(abs(item.remainingDays ?? 0)) 天"
                    : item.isExpiringSoon ? "临期 \(item.remainingDays ?? 0) 天" : nil
                return CheckinEntry(
                    id: item.uuid,
                    name: item.name,
                    location: item.quantityText.isEmpty ? (item.isOwned ? "在用" : "暂无") : "存余 \(item.quantityText)",
                    warning: expiryWarning,
                    imagePath: item.imagePath
                )
            }
        }
    }

    // MARK: - 本地通知排程

    /// 为某类物品重排本地提醒
    func rescheduleNotification(for kind: InventoryKind) async {
        guard let reminder = reminders.first(where: { $0.kind == kind }) else { return }
        await NotificationService.shared.scheduleReminder(
            kind: kind,
            nextDueAt: reminder.nextDueAt,
            cycleDays: reminder.cycleDays
        )
    }

    /// 重排全部提醒（家庭参数变更或完成盘点后调用）
    func rescheduleAllNotifications() async {
        for reminder in reminders {
            await NotificationService.shared.scheduleReminder(
                kind: reminder.kind,
                nextDueAt: reminder.nextDueAt,
                cycleDays: reminder.cycleDays
            )
        }
    }

    // MARK: - 推荐

    /// 全量推荐结果（已排序）。在一次渲染内缓存，避免每个筛选标签都重算全量排名。
    private var rankedMatches: [RecipeMatch] {
        let snapshot = RecommendationEngine.snapshot(foodItems: foodItems, kitchenItems: kitchenItems)
        return engine.rank(recipes: recipes, snapshot: snapshot)
    }

    /// 当前推荐结果（先按搜索词模糊过滤，再按筛选过滤，保持既有排序）
    var matches: [RecipeMatch] {
        let base = searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? rankedMatches
            : engine.search(query: searchText, in: rankedMatches)
        return engine.apply(recipeFilter.engineFilter, to: base)
    }

    /// 是否处于搜索态
    var isSearching: Bool {
        !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// 各筛选项下的数量，用于标签角标
    func count(for filter: RecipeFilter) -> Int {
        let base = searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? rankedMatches
            : engine.search(query: searchText, in: rankedMatches)
        return engine.apply(filter.engineFilter, to: base).count
    }

    /// 临期与过期食材
    var expiringItems: [FoodItem] {
        foodItems.filter { $0.remainingDays <= 2 }.sorted { $0.remainingDays < $1.remainingDays }
    }

    /// 取某层内的食材。
    /// 从 foodItems 反查而非直接访问 shelf.items，
    /// 避免 SwiftData 关系数组在写入后未刷新的问题。
    func items(in shelf: Shelf) -> [FoodItem] {
        foodItems.filter { $0.shelf?.uuid == shelf.uuid }.sorted { $0.name < $1.name }
    }

    func kitchenItems(in section: KitchenSection) -> [KitchenItem] {
        kitchenItems.filter { $0.kind == section.kind }
    }

    // MARK: - 食材增删改

    @discardableResult
    func addItem(name: String,
                 category: FoodCategory,
                 quantity: Double,
                 unit: String,
                 remainingDays: Int,
                 to shelf: Shelf?,
                 source: ItemSource = .manual) -> FoodItem {
        let item = FoodItem(name: name,
                            category: category,
                            quantity: quantity,
                            unit: unit,
                            remainingDays: remainingDays,
                            source: source)
        item.shelf = shelf
        item.updatedAt = Date()
        modelContext.insert(item)
        save()
        // 关键：内存态必须同步刷新，否则列表/推荐看不到刚添加的食材
        reload()
        return item
    }

    /// 移动食材到其他层（拖拽或菜单触发）
    func move(item: FoodItem, to shelf: Shelf) {
        item.shelf = shelf
        item.updatedAt = Date()
        save()
    }

    func update(item: FoodItem, quantity: Double, unit: String, remainingDays: Int) {
        item.quantity = quantity
        item.unit = unit
        item.remainingDays = remainingDays
        item.updatedAt = Date()
        save()
    }

    func delete(item: FoodItem) {
        modelContext.delete(item)
        save()
    }

    // MARK: - 厨房清单

    func toggle(kitchenItem: KitchenItem) {
        kitchenItem.isOwned.toggle()
        kitchenItem.updatedAt = Date()
        save()
    }

    @discardableResult
    func addKitchenItem(name: String, kind: KitchenItemKind, quantity: String = "", remainingDays: Int? = nil) -> KitchenItem {
        let item = KitchenItem(name: name, kind: kind, quantityText: quantity, remainingDays: remainingDays)
        modelContext.insert(item)
        save()
        // 与 addItem 同理：刷新内存态，新增后立即出现在厨房清单
        reload()
        return item
    }

    /// 更新常备食材/调味品的保质期（nil 表示清除保质期）
    func updateExpiry(kitchenItem: KitchenItem, remainingDays: Int?) {
        kitchenItem.remainingDays = remainingDays
        kitchenItem.expiryUpdatedAt = Date()
        kitchenItem.updatedAt = Date()
        save()
        reload()
    }

    /// 重命名厨房物品（自定义厨具/常备需可改名）
    func rename(kitchenItem: KitchenItem, name: String, quantity: String) {
        kitchenItem.name = name
        kitchenItem.quantityText = quantity
        kitchenItem.updatedAt = Date()
        save()
        reload()
    }

    /// 常备/调味品中临期或过期的条目
    var expiringKitchenItems: [KitchenItem] {
        kitchenItems
            .filter { $0.hasExpiryWarning }
            .sorted { ($0.remainingDays ?? 999) < ($1.remainingDays ?? 999) }
    }

    func delete(kitchenItem: KitchenItem) {
        // 一并清理本地图片文件，避免沙盒残留
        if let path = kitchenItem.imagePath {
            imageStore.deleteImage(named: path)
        }
        modelContext.delete(kitchenItem)
        save()
    }

    // MARK: - 厨具实物图片

    /// 用真实照片替换厨具图标。
    ///
    /// 流程：压缩 → 写本地沙盒 → 记模型。图片只存本机，不同步。
    @discardableResult
    func setImage(_ image: UIImage, for kitchenItem: KitchenItem) -> Bool {
        // 先删旧图，避免覆盖后残留
        if let old = kitchenItem.imagePath {
            imageStore.deleteImage(named: old)
        }

        do {
            let path = try imageStore.save(image: image, for: kitchenItem.uuid)
            kitchenItem.imagePath = path
            kitchenItem.imageUpdatedAt = Date()
            kitchenItem.updatedAt = Date()
            save()
            return true
        } catch {
            print("[KitchenMate] 保存图片失败: \(error.localizedDescription)")
            return false
        }
    }

    /// 移除厨具图片，恢复默认图标
    func clearImage(for kitchenItem: KitchenItem) {
        if let path = kitchenItem.imagePath {
            imageStore.deleteImage(named: path)
        }
        kitchenItem.imagePath = nil
        kitchenItem.imageUpdatedAt = nil
        kitchenItem.updatedAt = Date()
        save()
    }

    /// 读取厨具的本地图片
    func image(for kitchenItem: KitchenItem) -> UIImage? {
        guard let path = kitchenItem.imagePath else { return nil }
        return imageStore.loadImage(named: path)
    }

    // MARK: - 菜谱

    @discardableResult
    func saveRecipe(name: String,
                    category: RecipeCategory,
                    minutes: Int,
                    difficulty: String,
                    ingredients: [String],
                    tools: [String],
                    steps: [String],
                    editing existing: Recipe? = nil) -> Recipe {
        let recipe = existing ?? Recipe(name: name,
                                        category: category,
                                        cookingMinutes: minutes,
                                        difficulty: difficulty,
                                        isCustom: true)
        if existing == nil {
            modelContext.insert(recipe)
        } else {
            recipe.name = name
            recipe.category = category
            recipe.cookingMinutes = minutes
            recipe.difficulty = difficulty
        }
        recipe.updatedAt = Date()

        // 重建关联（简单可靠，避免增量 diff 的边界问题）
        recipe.ingredients.forEach { modelContext.delete($0) }
        recipe.tools.forEach { modelContext.delete($0) }
        recipe.steps.forEach { modelContext.delete($0) }

        for ing in ingredients {
            let ri = RecipeIngredient(name: ing)
            ri.recipe = recipe
            modelContext.insert(ri)
        }
        for tool in tools {
            let rt = RecipeTool(name: tool)
            rt.recipe = recipe
            modelContext.insert(rt)
        }
        for (i, step) in steps.enumerated() {
            let rs = RecipeStep(order: i, detail: step)
            rs.recipe = recipe
            modelContext.insert(rs)
        }

        save()
        return recipe
    }

    func delete(recipe: Recipe) {
        modelContext.delete(recipe)
        save()
    }

    // MARK: - 冰箱结构

    @discardableResult
    func addCompartment(name: String, type: CompartmentType) -> FridgeCompartment {
        let comp = FridgeCompartment(name: name,
                                      type: type,
                                      temperatureRange: type == .freezer ? "-18°C" : "2~6°C",
                                      sortOrder: compartments.count)
        modelContext.insert(comp)
        save()
        return comp
    }

    @discardableResult
    func addShelf(to compartment: FridgeCompartment, name: String) -> Shelf {
        let shelf = Shelf(name: name, sortOrder: compartment.shelves.count)
        shelf.compartment = compartment
        modelContext.insert(shelf)
        save()
        return shelf
    }

    func delete(shelf: Shelf) {
        // 该层食材一并移除（级联已配置，这里显式清理以保证 SwiftData 行为确定）
        for item in shelf.items {
            modelContext.delete(item)
        }
        modelContext.delete(shelf)
        save()
    }

    func rename(compartment: FridgeCompartment, name: String, type: CompartmentType) {
        compartment.name = name
        compartment.type = type
        // 只在温度从未被自定义时才跟随类型重置；已有自定义温度则保留
        let defaults = type == .freezer ? "-18°C" : "2~6°C"
        let legacyDefaults = ["-18°C", "2~6°C", "-18℃", "2~6℃"]
        if legacyDefaults.contains(compartment.temperatureRange) {
            compartment.temperatureRange = defaults
        }
        save()
        reload()
    }

    /// 修改分区温度设置（用户自定义文案，如 "0~4°C"）
    func updateTemperature(compartment: FridgeCompartment, range: String) {
        let trimmed = range.trimmingCharacters(in: .whitespacesAndNewlines)
        compartment.temperatureRange = trimmed.isEmpty
            ? (compartment.type == .freezer ? "-18°C" : "2~6°C")
            : trimmed
        save()
        reload()
    }

    func rename(shelf: Shelf, name: String, note: String) {
        shelf.name = name
        shelf.note = note
        save()
        reload()
    }

    // MARK: - 门与门格

    /// 新增一扇门（冷藏门 / 冷冻门）
    @discardableResult
    func addDoor(to compartment: FridgeCompartment, name: String) -> FridgeDoor {
        let door = FridgeDoor(name: name, sortOrder: compartment.doors.count)
        door.compartment = compartment
        modelContext.insert(door)
        save()
        return door
    }

    /// 在门上新增一个储物格
    @discardableResult
    func addDoorShelf(to door: FridgeDoor, name: String) -> Shelf {
        let shelf = Shelf(name: name, sortOrder: door.shelves.count)
        shelf.door = door
        // 门格同时挂到分区上，便于统一遍历
        shelf.compartment = door.compartment
        modelContext.insert(shelf)
        save()
        return shelf
    }

    /// 删除门（其门格与门格内食材一并移除）
    func delete(door: FridgeDoor) {
        for shelf in door.shelves {
            for item in shelf.items {
                modelContext.delete(item)
            }
            modelContext.delete(shelf)
        }
        modelContext.delete(door)
        save()
    }

    /// 删除门格（其内食材一并移除）
    func delete(doorShelf: Shelf) {
        for item in doorShelf.items {
            modelContext.delete(item)
        }
        modelContext.delete(doorShelf)
        save()
    }

    func rename(door: FridgeDoor, name: String) {
        door.name = name
        save()
    }

    // MARK: - 轻提示

    /// 展示一条自动消失的轻提示。多次调用以最后一次为准。
    func flash(_ message: String) {
        toastMessage = message
    }

    // MARK: - 持久化

    private func save() {
        do {
            try modelContext.save()
        } catch {
            // 持久化失败不能影响 UI：内存态仍可用，下次变更时一并落库
            print("[KitchenMate] 本地持久化失败: \(error.localizedDescription)")
        }
    }
}

// MARK: - Tab

enum AppTab: String, CaseIterable, Identifiable {
    case fridge, kitchen, discover, me

    var id: String { rawValue }

    var title: String {
        switch self {
        case .fridge: return "冰箱"
        case .kitchen: return "厨房"
        case .discover: return "发现"
        case .me: return "我的"
        }
    }

    var icon: String {
        switch self {
        case .fridge: return "refrigerator"
        case .kitchen: return "frying.pan"
        case .discover: return "sparkles"
        case .me: return "person"
        }
    }
}
