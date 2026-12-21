import Foundation
import SwiftData

// MARK: - 食材分类

enum FoodCategory: String, Codable, CaseIterable, Identifiable {
    case vegetable, meat, seafood, dairy, fruit, grain, spice, other

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .vegetable: return "蔬菜"
        case .meat: return "肉蛋"
        case .seafood: return "水产"
        case .dairy: return "乳品"
        case .fruit: return "水果"
        case .grain: return "主食"
        case .spice: return "调料"
        case .other: return "其他"
        }
    }

    var hexColor: String {
        switch self {
        case .vegetable: return "5B8C5A"
        case .meat: return "C0574C"
        case .seafood: return "3E8E9C"
        case .dairy: return "D9A33F"
        case .fruit: return "C9713F"
        case .grain: return "A8894E"
        case .spice: return "8A6BA8"
        case .other: return "7C8A93"
        }
    }
}

// MARK: - 周期盘点

/// 被盘点的对象类别
enum InventoryKind: String, Codable, CaseIterable, Identifiable {
    case fridge, seasoning, staple, cookware

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .fridge: return "冰箱食材"
        case .seasoning: return "调味品"
        case .staple: return "常备食材"
        case .cookware: return "厨具"
        }
    }

    var shortName: String {
        switch self {
        case .fridge: return "冰箱"
        case .seasoning: return "调料"
        case .staple: return "米面"
        case .cookware: return "厨具"
        }
    }

    /// 相对「冰箱食材」周期的权重。
    /// 冰箱食材消耗最快故周期最短；厨具几乎不变故周期最长。
    var cycleWeight: Double {
        switch self {
        case .fridge: return 1.0
        case .seasoning: return 2.6
        case .staple: return 2.0
        case .cookware: return 4.5
        }
    }

    var minCycleDays: Int {
        switch self {
        case .fridge: return 1
        case .seasoning: return 5
        case .staple: return 3
        case .cookware: return 14
        }
    }

    var maxCycleDays: Int {
        switch self {
        case .fridge: return 21
        case .seasoning: return 90
        case .staple: return 60
        case .cookware: return 180
        }
    }
}

/// 做饭频率档位
enum CookFrequency: String, Codable, CaseIterable, Identifiable {
    case daily, fiveTimes, threeTimes, twoTimes, once, rare

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .daily: return "几乎每天做"
        case .fiveTimes: return "每周 4-5 次"
        case .threeTimes: return "每周 3 次"
        case .twoTimes: return "每周 2 次"
        case .once: return "每周 1 次"
        case .rare: return "很少做"
        }
    }

    var perWeekText: String {
        switch self {
        case .daily: return "≥7 次"
        case .fiveTimes: return "4-5 次"
        case .threeTimes: return "3 次"
        case .twoTimes: return "2 次"
        case .once: return "1 次"
        case .rare: return "不足 1 次"
        }
    }

    /// 系数越小 = 消耗越快 = 盘点周期越短
    var factor: Double {
        switch self {
        case .daily: return 0.50
        case .fiveTimes: return 0.68
        case .threeTimes: return 0.85
        case .twoTimes: return 1.00
        case .once: return 1.30
        case .rare: return 1.70
        }
    }
}

/// 家庭画像：人数 + 做饭频率 → 决定盘点周期
@Model
final class HouseholdProfile {
    /// 家庭人数 1...6
    var memberCount: Int = 2
    var cookFrequency: CookFrequency = CookFrequency.threeTimes
    var updatedAt: Date = Date()

    init(memberCount: Int = 2, cookFrequency: CookFrequency = .threeTimes) {
        self.memberCount = memberCount
        self.cookFrequency = cookFrequency
    }

    /// 人数系数：人越多消耗越快，但采购批量限制了补货频率的缩短幅度
    func sizeFactor() -> Double {
        let table: [Double] = [1.0, 0.92, 0.84, 0.78, 0.74, 0.70]
        let idx = min(max(memberCount, 1), 6) - 1
        return table[idx]
    }

    /// 基准周期（天）：对应冰箱食材的盘点周期
    /// 基准定义 = 1 人 / 每周 3 次 = 7 天
    func baseCycleDays() -> Int {
        max(1, Int((7.0 * sizeFactor() * cookFrequency.factor).rounded()))
    }

    /// 某类别的盘点周期（天）
    func cycleDays(for kind: InventoryKind) -> Int {
        let raw = Int((Double(baseCycleDays()) * kind.cycleWeight).rounded())
        return min(kind.maxCycleDays, max(kind.minCycleDays, raw))
    }
}

/// 一类物品的盘点记录
@Model
final class InventoryCheckin {
    var uuid: UUID = UUID()
    var kind: InventoryKind = InventoryKind.fridge
    /// 上次盘点时间
    var lastCheckedAt: Date = Date()
    /// 上次盘点时记录的存量条数，用于判断盘点后是否有变动
    var lastCount: Int = 0

    init(kind: InventoryKind, lastCheckedAt: Date = Date(), lastCount: Int = 0) {
        self.uuid = uuid
        self.kind = kind
        self.lastCheckedAt = lastCheckedAt
        self.lastCount = lastCount
    }
}

// MARK: - 菜谱分类

enum RecipeCategory: String, Codable, CaseIterable, Identifiable {
    case dish, soup, dessert

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .dish: return "菜品"
        case .soup: return "汤品"
        case .dessert: return "甜品"
        }
    }

    var hexColor: String {
        switch self {
        case .dish: return "DD6238"
        case .soup: return "3D7EA6"
        case .dessert: return "B0609A"
        }
    }
}

// MARK: - 冰箱分区

/// 冷藏/冷冻等一个独立温区，可包含多个层
@Model
final class FridgeCompartment {
    var uuid: UUID = UUID()
    var name: String = ""
    var type: CompartmentType = CompartmentType.fridge
    var temperatureRange: String = "2~6°C"
    var sortOrder: Int = 0
    /// 冰箱门型（外观排布依据）。默认值保证旧存档平滑迁移。
    /// @Model 宏要求默认值使用全限定枚举名。
    var style: FridgeStyle = FridgeStyle.double

    @Relationship(deleteRule: .cascade, inverse: \Shelf.compartment)
    var shelves: [Shelf] = []

    /// 门上的储物格（冷藏门/冷冻门）。门格与柜内层同样可存放食材，
    /// 但温度波动更大，乳制品与开封调味品需注意保质期。
    @Relationship(deleteRule: .cascade, inverse: \FridgeDoor.compartment)
    var doors: [FridgeDoor] = []

    init(uuid: UUID = UUID(),
         name: String,
         type: CompartmentType,
         temperatureRange: String,
         sortOrder: Int = 0,
         style: FridgeStyle = .double) {
        self.uuid = uuid
        self.name = name
        self.type = type
        self.temperatureRange = temperatureRange
        self.sortOrder = sortOrder
        self.style = style
    }

    /// 全部储物位：柜内层 + 门格
    var allStorageSlots: [StorageSlot] {
        shelves.map { StorageSlot(shelf: $0, door: nil) }
            + doors.flatMap { door in
                door.shelves.map { StorageSlot(shelf: $0, door: door) }
            }
    }
}

/// 冰箱门（冷藏门 / 冷冻门），门上可有多格
@Model
final class FridgeDoor {
    var uuid: UUID = UUID()
    var name: String = ""
    var sortOrder: Int = 0
    /// 门在人的左/右侧（外观上横向排布用）
    var side: DoorSide = DoorSide.single
    /// 门轴方向
    var hinge: HingeDirection = HingeDirection.left

    var compartment: FridgeCompartment?

    @Relationship(deleteRule: .cascade, inverse: \Shelf.door)
    var shelves: [Shelf] = []

    init(uuid: UUID = UUID(),
         name: String,
         sortOrder: Int = 0,
         side: DoorSide = .single,
         hinge: HingeDirection = .left) {
        self.uuid = uuid
        self.name = name
        self.sortOrder = sortOrder
        self.side = side
        self.hinge = hinge
    }
}

/// 统一的「储物位」视图模型：屏蔽柜内层与门格的差异
struct StorageSlot: Identifiable, Hashable {
    let shelf: Shelf
    let door: FridgeDoor?

    var id: UUID { shelf.uuid }
    var name: String { shelf.name }
    var note: String { shelf.note }
    var isDoor: Bool { door != nil }
    var doorName: String? { door?.name }

    /// 完整位置文案，如「冷藏室 · 冷藏门 · 上门格」
    var locationText: String {
        guard let comp = shelf.compartment else { return name }
        if let doorName { return "\(comp.name) · \(doorName) · \(name)" }
        return "\(comp.name) · \(name)"
    }
}

/// 间室类型：按 GB/T 8059 区分变温/软冻/零度保鲜/果蔬室，不与冷藏冷冻混为一谈。
/// 新增 case 只追加在末尾，保证 Codable 存档兼容旧数据（rawValue 稳定）。
enum CompartmentType: String, Codable, CaseIterable {
    case fridge, freezer, variable, softFreeze, chiller0C, crisper

    var displayName: String {
        switch self {
        case .fridge: return "冷藏室"
        case .freezer: return "冷冻室"
        case .variable: return "变温室"
        case .softFreeze: return "软冷冻"
        case .chiller0C: return "零度保鲜"
        case .crisper: return "果蔬室"
        }
    }

    var defaultTemperature: String {
        switch self {
        case .fridge: return "2~6°C"
        case .freezer: return "-18°C"
        case .variable: return "-18~8°C"
        case .softFreeze: return "-7°C"
        case .chiller0C: return "0°C"
        case .crisper: return "3~8°C"
        }
    }

    var isFrozen: Bool {
        switch self {
        case .freezer, .variable: return true
        default: return false
        }
    }
}

/// 冰箱门型（开门方式）。与 Demo FRIDGE_STYLES 一一对应。
enum FridgeStyle: String, Codable, CaseIterable, Identifiable {
    case single, double, three, sideBySide, four, french, japanese, custom

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .single: return "单开门"
        case .double: return "上1门下1门"
        case .three: return "三门"
        case .sideBySide: return "对开门"
        case .four: return "十字四门"
        case .french: return "法式多门"
        case .japanese: return "日式多门"
        case .custom: return "自定义"
        }
    }

    /// 是否左右对开（外观需要横向排布）；其余门型纵向。
    var isSideBySide: Bool { self == .sideBySide }
}

/// 门在人的左/右侧，以及门轴方向。
enum DoorSide: String, Codable, CaseIterable {
    case left, right, single
    var displayName: String {
        switch self {
        case .left: return "左门"
        case .right: return "右门"
        case .single: return "单门"
        }
    }
}

enum HingeDirection: String, Codable, CaseIterable {
    case left, right
    var displayName: String { self == .left ? "左开（轴在左）" : "右开（轴在右）" }
    var icon: String { self == .left ? "↩" : "↪" }
}

// MARK: - 层

@Model
final class Shelf {
    var uuid: UUID = UUID()
    var name: String = ""
    var note: String = ""
    var sortOrder: Int = 0

    var compartment: FridgeCompartment?
    /// 若该层位于冰箱门上，则指向所属的门
    var door: FridgeDoor?

    @Relationship(deleteRule: .cascade, inverse: \FoodItem.shelf)
    var items: [FoodItem] = []

    init(uuid: UUID = UUID(), name: String, note: String = "", sortOrder: Int = 0) {
        self.uuid = uuid
        self.name = name
        self.note = note
        self.sortOrder = sortOrder
    }

    /// 是否为门储物格
    var isDoorSlot: Bool { door != nil }

    /// 完整位置文案：冷藏室 · 冷藏门 · 上门格
    var locationText: String {
        guard let comp = compartment else { return name }
        if let door { return "\(comp.name) · \(door.name) · \(name)" }
        return "\(comp.name) · \(name)"
    }

    /// 该层是否可放入指定食材（生熟分区建议）
    func canAccept(_ item: FoodItem) -> Bool {
        guard let compartment else { return true }
        // 冷冻层只收生鲜速冻，冷藏下层收生鲜，上层收熟食
        switch compartment.type {
        case .freezer, .variable, .softFreeze:
            return true
        case .fridge, .chiller0C, .crisper:
            return !item.isRawMeat || name.contains("下层") || name.contains("生鲜")
        }
    }
}

// MARK: - 冰箱内食材

@Model
final class FoodItem {
    var uuid: UUID = UUID()
    var name: String = ""
    var category: FoodCategory = FoodCategory.other
    var quantity: Double = 1
    var unit: String = "份"
    /// 剩余保鲜天数，负数表示已过期
    var remainingDays: Int = 7
    var addedAt: Date = Date()
    /// 识别来源：手动录入 / 拍照识别
    var source: ItemSource = ItemSource.manual
    var updatedAt: Date = Date()

    var shelf: Shelf?

    init(uuid: UUID = UUID(),
         name: String,
         category: FoodCategory = .other,
         quantity: Double = 1,
         unit: String = "份",
         remainingDays: Int = 7,
         source: ItemSource = .manual) {
        self.uuid = uuid
        self.name = name
        self.category = category
        self.quantity = quantity
        self.unit = unit
        self.remainingDays = remainingDays
        self.source = source
    }

    var isExpired: Bool { remainingDays < 0 }
    var isExpiringSoon: Bool { remainingDays >= 0 && remainingDays <= 2 }

    var expiryDate: Date {
        Calendar.current.date(byAdding: .day, value: remainingDays, to: Date()) ?? Date()
    }

    /// 是否为生鲜肉类（用于生熟分区建议）
    var isRawMeat: Bool {
        category == .meat && !name.contains("蛋")
    }
}

enum ItemSource: String, Codable {
    case manual, camera
}

// MARK: - 厨房物品

/// 厨具 / 调味品 / 常备食材 三类统一建模，用 kind 区分
@Model
final class KitchenItem {
    var uuid: UUID = UUID()
    var name: String = ""
    var kind: KitchenItemKind = KitchenItemKind.cookware
    var isOwned: Bool = true
    var quantityText: String = ""
    var updatedAt: Date = Date()

    /// 用户替换的实物图片：缩略图写入
    /// Application Support/kitchenmate/thumbnails/<uuid>.jpg
    /// 这里只存相对路径，避免在 SwiftData 里塞二进制导致数据库膨胀。
    /// 图片只存本机，不同步。
    var imagePath: String?
    /// 图片替换时间，用于展示「上次更新图片」
    var imageUpdatedAt: Date?

    /// 剩余保质期天数。nil 表示未设置（如厨具、多数调味品无需保质期）。
    /// 常备食材（米面粮油）可设置，临期时厨房页会提示。
    var remainingDays: Int?
    /// 保质期最近一次更新时间
    var expiryUpdatedAt: Date?

    init(uuid: UUID = UUID(),
         name: String,
         kind: KitchenItemKind,
         isOwned: Bool = true,
         quantityText: String = "",
         imagePath: String? = nil,
         remainingDays: Int? = nil) {
        self.uuid = uuid
        self.name = name
        self.kind = kind
        self.isOwned = isOwned
        self.quantityText = quantityText
        self.imagePath = imagePath
        self.remainingDays = remainingDays
        self.expiryUpdatedAt = remainingDays == nil ? nil : Date()
    }

    var hasImage: Bool { imagePath != nil }

    /// 已过期
    var isExpired: Bool { guard let d = remainingDays else { return false }; return d < 0 }
    /// 临期（0~2 天）
    var isExpiringSoon: Bool { guard let d = remainingDays else { return false }; return d >= 0 && d <= 2 }
    /// 设置了保质期且临期或过期
    var hasExpiryWarning: Bool { remainingDays != nil && (isExpired || isExpiringSoon) }
}

enum KitchenItemKind: String, Codable, CaseIterable, Identifiable {
    case cookware, seasoning, staple

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .cookware: return "厨具"
        case .seasoning: return "调味品"
        case .staple: return "常备食材"
        }
    }
}

// MARK: - 菜谱

/// 内置菜谱的详细内容（四段式）。只读展示数据，以 JSON 形式随 Recipe 存储，
/// 不建独立 SwiftData 实体——它不参与查询，用 Blob 最简单可靠。
struct RecipeDetail: Codable, Hashable {
    struct Ingredient: Codable, Hashable {
        var name: String
        var quantity: String?
        var unit: String?
        var kind: String
        var optional: Bool
    }
    struct Step: Codable, Hashable {
        var order: Int
        var text: String
        var version: String?
        var heat: String?
        var duration: String?
        var cue: String?
    }
    struct Ratio: Codable, Hashable {
        var name: String
        var parts: [String]
        var source: String?
    }
    var description: String
    var difficulty: Int?
    var calories: Int?
    var categoryLabel: String
    var ingredients: [Ingredient]
    var optionalIngredients: [Ingredient]
    var prep: [Step]
    var ratios: [Ratio]
    var cooking: [Step]
    var notes: [String]
    var needsReview: Bool
    var sourceUrl: String
}

@Model
final class Recipe {
    var uuid: UUID = UUID()
    var name: String = ""
    var category: RecipeCategory = RecipeCategory.dish
    var cookingMinutes: Int = 20
    var difficulty: String = "简单"
    var isCustom: Bool = false
    var updatedAt: Date = Date()
    /// 四段详情的 JSON（RecipeDetail 编码），自定义菜谱为空字符串
    var detailJSON: String = ""

    @Relationship(deleteRule: .cascade, inverse: \RecipeIngredient.recipe)
    var ingredients: [RecipeIngredient] = []

    @Relationship(deleteRule: .cascade, inverse: \RecipeTool.recipe)
    var tools: [RecipeTool] = []

    @Relationship(deleteRule: .cascade, inverse: \RecipeStep.recipe)
    var steps: [RecipeStep] = []

    init(uuid: UUID = UUID(),
         name: String,
         category: RecipeCategory = .dish,
         cookingMinutes: Int = 20,
         difficulty: String = "简单",
         isCustom: Bool = false) {
        self.uuid = uuid
        self.name = name
        self.category = category
        self.cookingMinutes = cookingMinutes
        self.difficulty = difficulty
        self.isCustom = isCustom
    }
}

enum IngredientSource: String, Codable {
    case fridge, staple, seasoning
}

/// 菜谱所需食材（按名称匹配冰箱/常备/调料）
@Model
final class RecipeIngredient {
    var uuid: UUID = UUID()
    var name: String = ""
    /// 从哪一类来源取：冰箱 / 常备食材 / 调味品
    var sourceKind: IngredientSource = IngredientSource.fridge
    var isOptional: Bool = false

    var recipe: Recipe?

    init(uuid: UUID = UUID(), name: String, sourceKind: IngredientSource = .fridge, isOptional: Bool = false) {
        self.uuid = uuid
        self.name = name
        self.sourceKind = sourceKind
        self.isOptional = isOptional
    }
}

/// 菜谱所需厨具
@Model
final class RecipeTool {
    var uuid: UUID = UUID()
    var name: String = ""
    var recipe: Recipe?

    init(uuid: UUID = UUID(), name: String) {
        self.uuid = uuid
        self.name = name
    }
}

/// 制作步骤
@Model
final class RecipeStep {
    var uuid: UUID = UUID()
    var order: Int = 0
    var detail: String = ""
    var recipe: Recipe?

    init(uuid: UUID = UUID(), order: Int, detail: String) {
        self.uuid = uuid
        self.order = order
        self.detail = detail
    }
}

// MARK: - 盘点条目

/// 盘点页的单行条目（值类型，不入 SwiftData）
struct CheckinEntry: Identifiable, Hashable {
    let id: UUID
    let name: String
    /// 位置或存量描述
    let location: String
    /// 异常提示（如临期）
    let warning: String?
    /// 实物图片相对路径（厨具/调味品可能有）
    let imagePath: String?

    init(id: UUID, name: String, location: String, warning: String? = nil, imagePath: String? = nil) {
        self.id = id
        self.name = name
        self.location = location
        self.warning = warning
        self.imagePath = imagePath
    }
}
