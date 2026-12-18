import Foundation
import SwiftData

/// 首次启动时注入演示数据，方便体验。
/// 正式版本可移除，或改为云端下发的基础菜谱库。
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

        // 内置菜谱
        let recipes: [(String, RecipeCategory, Int, String, [String], [String], [String])] = [
            ("番茄炒蛋", .dish, 10, "简单",
             ["西红柿", "鸡蛋", "小葱", "食用油", "盐"], ["炒锅", "刀具砧板"],
             ["西红柿切块，鸡蛋打散加少许盐。", "热油下蛋液炒至半凝固盛出。", "炒西红柿至出汁，回锅鸡蛋翻匀，撒葱花出锅。"]),
            ("蒜蓉西兰花", .dish, 12, "简单",
             ["西兰花", "大蒜", "盐", "食用油"], ["炒锅", "焯水篮"],
             ["西兰花掰小朵焯水。", "蒜末爆香，下西兰花翻炒调味。"]),
            ("香煎三文鱼", .dish, 18, "中等",
             ["三文鱼", "黄油", "盐", "白胡椒粉", "小葱", "柠檬"], ["平底锅"],
             ["三文鱼两面擦干，用盐和白胡椒粉腌 10 分钟。", "黄油化开，中火每面煎 3 分钟。", "出锅挤柠檬汁，撒葱花。"]),
            ("宫保鸡丁", .dish, 25, "中等",
             ["鸡胸肉", "花生米", "黄瓜", "干辣椒", "大蒜", "生抽", "香醋", "白糖", "淀粉", "食用油"], ["炒锅", "刀具砧板"],
             ["鸡胸切丁，用生抽淀粉抓匀腌 15 分钟。", "调宫保汁：生抽、香醋、糖、淀粉。", "爆香干辣椒蒜末，下鸡丁滑炒，加黄瓜花生米，淋汁翻匀。"]),
            ("麻婆豆腐", .dish, 20, "中等",
             ["豆腐", "牛肉末", "豆瓣酱", "花椒", "大蒜", "生抽", "淀粉", "小葱"], ["炒锅"],
             ["豆腐切块焯水去豆腥。", "炒牛肉末与豆瓣酱，加水下豆腐煮 3 分钟。", "勾芡两次，撒花椒粉葱花。"]),
            ("清蒸虾仁", .dish, 14, "简单",
             ["虾仁", "小葱", "大蒜", "生抽", "料酒"], ["蒸锅"],
             ["虾仁开背去虾线，淋料酒。", "水开后蒸 5 分钟。", "铺葱丝，淋蒸鱼豉油与热油。"]),
            ("土豆炖牛腩", .dish, 90, "较难",
             ["牛腩", "土豆", "胡萝卜", "洋葱", "生抽", "老抽", "料酒", "八角", "姜"], ["汤锅", "刀具砧板"],
             ["牛腩冷水下锅焯水去血沫。", "炒香葱姜八角，下牛腩加生抽老抽炖 60 分钟。", "加土豆胡萝卜再炖 25 分钟收汁。"]),
            ("番茄鸡蛋汤", .soup, 15, "简单",
             ["西红柿", "鸡蛋", "小葱", "盐", "香油", "食用油"], ["汤锅"],
             ["西红柿去皮切块炒出汁。", "加水煮开，淋蛋液成蛋花。", "调味出锅，滴香油撒葱花。"]),
            ("紫菜蛋花汤", .soup, 8, "简单",
             ["紫菜", "鸡蛋", "虾皮", "小葱", "香油", "盐"], ["汤锅"],
             ["水开下紫菜虾皮。", "淋入蛋液，静置 5 秒再搅。", "加盐香油，撒葱花。"]),
            ("冬瓜排骨汤", .soup, 75, "中等",
             ["排骨", "冬瓜", "姜", "料酒", "盐", "枸杞"], ["汤锅"],
             ["排骨焯水，加姜片料酒炖 45 分钟。", "下冬瓜块再炖 20 分钟。", "加盐枸杞即可。"]),
            ("玉米胡萝卜排骨汤", .soup, 80, "简单",
             ["排骨", "玉米", "胡萝卜", "姜", "盐"], ["汤锅", "刀具砧板"],
             ["排骨玉米胡萝卜切块焯水。", "全部下锅大火烧开转小火炖 70 分钟。", "出锅加盐。"]),
            ("杨枝甘露", .dessert, 25, "中等",
             ["芒果", "西柚", "椰浆", "淡奶油", "西米", "白糖"], ["搅拌机", "量勺量杯"],
             ["西米煮 15 分钟至透明，过冷水。", "芒果一半打成泥，一半切丁。", "椰浆淡奶油糖混合，加芒果泥与西米，最后拌入芒果丁和西柚粒。"]),
            ("红豆双皮奶", .dessert, 40, "较难",
             ["红豆", "牛奶", "蛋清", "白糖"], ["汤锅", "蒸锅", "保鲜盒"],
             ["牛奶煮至微沸倒入碗中放凉结出奶皮。", "沿碗边倒出牛奶，留奶皮，蛋清加糖打匀过筛回碗。", "奶皮盖回，中火蒸 15 分钟，铺煮好的红豆。"]),
            ("牛油果香蕉奶昔", .dessert, 5, "简单",
             ["牛油果", "香蕉", "牛奶", "蜂蜜"], ["搅拌机"],
             ["所有材料切块入搅拌机。", "打至顺滑，倒出即饮。"]),
            ("草莓奶油杯", .dessert, 10, "简单",
             ["草莓", "淡奶油", "白糖"], ["保鲜盒", "打蛋器"],
             ["淡奶油加糖打发至硬性发泡。", "草莓切片铺杯，挤上奶油。"])
        ]

        for (name, cat, minutes, diff, ings, tools, steps) in recipes {
            let recipe = Recipe(name: name, category: cat, cookingMinutes: minutes, difficulty: diff)
            context.insert(recipe)
            for ing in ings {
                let ri = RecipeIngredient(name: ing, sourceKind: sourceKind(for: ing))
                ri.recipe = recipe
                context.insert(ri)
            }
            for tool in tools {
                let rt = RecipeTool(name: tool)
                rt.recipe = recipe
                context.insert(rt)
            }
            for (i, step) in steps.enumerated() {
                let rs = RecipeStep(order: i, detail: step)
                rs.recipe = recipe
                context.insert(rs)
            }
        }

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

    /// 判定食材应从冰箱 / 常备 / 调料中的哪一类匹配
    private static func sourceKind(for name: String) -> IngredientSource {
        let seasonings: Set<String> = ["盐", "糖", "白糖", "生抽", "老抽", "蚝油", "食用油",
                                       "香油", "料酒", "白胡椒粉", "豆瓣酱", "花椒",
                                       "淀粉", "八角", "香醋", "白醋", "味精"]
        let staples: Set<String> = ["大米", "面粉", "挂面", "白糖", "淀粉", "食用油", "红豆"]
        if seasonings.contains(name) { return .seasoning }
        if staples.contains(name) { return .staple }
        return .fridge
    }
}
