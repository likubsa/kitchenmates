import Foundation
import SwiftData

/// 首次启动时注入内置菜谱与演示数据。
/// 内置菜谱来自 HowToCook（Unlicense），随 App 打包，离线可用。
enum SeedData {

    @MainActor
    static func installIfNeeded(context: ModelContext) {
        let existing = (try? context.fetch(FetchDescriptor<Recipe>())) ?? []
        guard existing.isEmpty else { return }

        // 冰箱结构
        let cold = FridgeCompartment(name: "冷藏室", type: .fridge, temperatureRange: "2~6°C", sortOrder: 0)
        let freezer = FridgeCompartment(name: "冷冻室", type: .freezer, temperatureRange: "-18°C", sortOrder: 1)
        context.insert(cold)
        context.insert(freezer)

        let coldShelves = [
            Shelf(name: "上层", note: "熟食/开封", sortOrder: 0),
            Shelf(name: "中层", note: "奶制品/蛋类", sortOrder: 1),
            Shelf(name: "下层", note: "生鲜/待处理", sortOrder: 2),
            Shelf(name: "果蔬抽屉", note: "蔬果保鲜", sortOrder: 3)
        ]
        let freezerShelves = [
            Shelf(name: "冷冻上层", note: "速冻/面点", sortOrder: 0),
            Shelf(name: "冷冻下层", note: "肉类长期", sortOrder: 1)
        ]
        for (i, s) in coldShelves.enumerated() {
            s.compartment = cold
            s.sortOrder = i
            context.insert(s)
        }
        for (i, s) in freezerShelves.enumerated() {
            s.compartment = freezer
            s.sortOrder = i
            context.insert(s)
        }

        // 门储物格：冷藏门 3 格 + 冷冻门 1 格
        let coldDoor = FridgeDoor(name: "冷藏门", sortOrder: 0)
        coldDoor.compartment = cold
        context.insert(coldDoor)

        let coldDoorShelves = [
            Shelf(name: "上门格", note: "瓶装饮料/牛奶", sortOrder: 0),
            Shelf(name: "中门格", note: "酱料/开封调味", sortOrder: 1),
            Shelf(name: "下门格", note: "鸡蛋/果酱", sortOrder: 2)
        ]
        for (i, s) in coldDoorShelves.enumerated() {
            s.compartment = cold
            s.door = coldDoor
            s.sortOrder = i
            context.insert(s)
        }

        let freezerDoor = FridgeDoor(name: "冷冻门", sortOrder: 0)
        freezerDoor.compartment = freezer
        context.insert(freezerDoor)

        let freezerDoorShelf = Shelf(name: "冷冻门格", note: "速冻/冰袋", sortOrder: 0)
        freezerDoorShelf.compartment = freezer
        freezerDoorShelf.door = freezerDoor
        context.insert(freezerDoorShelf)

        // 冰箱内食材
        let itemSpecs: [(String, FoodCategory, Double, String, Int, Int)] = [
            ("西红柿", .vegetable, 3, "个", 4, 2),
            ("鸡蛋", .meat, 8, "枚", 12, 1),
            ("牛奶", .dairy, 1, "盒", 3, 1),
            ("大白菜", .vegetable, 1, "颗", 6, 3),
            ("胡萝卜", .vegetable, 4, "根", 11, 3),
            ("五花肉", .meat, 400, "克", 60, 5),
            ("鸡胸肉", .meat, 300, "克", 2, 2),
            ("虾仁", .seafood, 200, "克", 25, 4),
            ("豆腐", .other, 1, "块", 3, 1),
            ("黄瓜", .vegetable, 2, "根", 5, 3),
            ("苹果", .fruit, 3, "个", 9, 0),
            ("酸奶", .dairy, 4, "杯", 1, 1),
            ("速冻饺子", .grain, 20, "个", 90, 4),
            ("芝士片", .dairy, 6, "片", 28, 0),
            ("大蒜", .vegetable, 1, "头", 18, 2),
            ("小葱", .vegetable, 1, "把", 3, 3),
            ("三文鱼", .seafood, 150, "克", 40, 5),
            ("生菜", .vegetable, 2, "袋", 2, 3),
            ("黄油", .dairy, 1, "块", 45, 1),
            ("剩饭", .grain, 1, "盒", 1, 0)
        ]
        let allShelves = coldShelves + freezerShelves
        for (name, cat, qty, unit, days, shelfIndex) in itemSpecs {
            let item = FoodItem(name: name, category: cat, quantity: qty, unit: unit, remainingDays: days)
            item.shelf = allShelves[shelfIndex]
            context.insert(item)
        }

        // 门储物格内的食材
        let doorItemSpecs: [(String, FoodCategory, Double, String, Int, Int)] = [
            ("气泡水", .other, 2, "瓶", 120, 0),
            ("酸奶", .dairy, 2, "杯", 9, 0),
            ("沙拉酱", .spice, 1, "瓶", 60, 1),
            ("番茄酱", .spice, 2, "瓶", 150, 1),
            ("果酱", .other, 1, "罐", 30, 2),
            ("冰袋", .other, 4, "个", 365, 0)
        ]
        let doorShelves = coldDoorShelves + [freezerDoorShelf]
        for (name, cat, qty, unit, days, shelfIndex) in doorItemSpecs {
            let item = FoodItem(name: name, category: cat, quantity: qty, unit: unit, remainingDays: days)
            item.shelf = doorShelves[shelfIndex]
            context.insert(item)
        }

        // 厨房清单
        let cookware = ["炒锅", "汤锅", "蒸锅", "烤箱", "微波炉", "平底锅", "砂锅",
                        "空气炸锅", "电饭煲", "刀具砧板", "打蛋器", "保鲜盒", "焯水篮", "量勺量杯"]
        for name in cookware {
            context.insert(KitchenItem(name: name, kind: .cookware, isOwned: name != "砂锅" && name != "焯水篮"))
        }
        let seasoning = ["盐", "生抽", "老抽", "蚝油", "食用油", "香油", "料酒",
                         "白胡椒粉", "豆瓣酱", "鸡精", "番茄酱", "咖喱块", "花椒", "白芝麻"]
        for name in seasoning {
            context.insert(KitchenItem(name: name, kind: .seasoning, isOwned: !["鸡精", "番茄酱", "咖喱块", "白芝麻"].contains(name)))
        }
        let staples: [(String, String, Bool)] = [
            ("大米", "5kg", true), ("面粉", "2kg", true), ("挂面", "1kg", true),
            ("食用油", "1.8L", true), ("白糖", "400g", true), ("淀粉", "300g", false),
            ("红豆", "250g", true), ("燕麦片", "500g", true)
        ]
        for (name, qty, owned) in staples {
            context.insert(KitchenItem(name: name, kind: .staple, isOwned: owned, quantityText: qty))
        }

        // 内置菜谱：从 App bundle 的 recipes.json 加载（HowToCook，Unlicense）
        // 首次启动时导入 340+ 道，之后不再重复导入，用户自定义菜谱不受影响
        _ = BuiltinRecipeLoader.installIfNeeded(context: context)

        // 家庭画像与初始盘点记录
        // 上次盘点时间刻意错开，让四类物品落在「逾期 / 临近 / 周期内」三种状态上，
        // 便于在演示中直观看到提醒分级。
        context.insert(HouseholdProfile(memberCount: 2, cookFrequency: .threeTimes))

        let day: TimeInterval = 86_400
        let now = Date()
        let checkinSpecs: [(InventoryKind, Double, Int)] = [
            (.fridge, -3, 26),
            (.seasoning, -12, 11),
            (.staple, -16, 8),
            (.cookware, -9, 12)
        ]
        for (kind, daysAgo, count) in checkinSpecs {
            let record = InventoryCheckin(
                kind: kind,
                lastCheckedAt: now.addingTimeInterval(daysAgo * day),
                lastCount: count
            )
            context.insert(record)
        }

        try? context.save()
    }
}
