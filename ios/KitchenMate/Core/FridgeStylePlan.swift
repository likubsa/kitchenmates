import Foundation

/// 冰箱门型 → 分区/门格模板（与 Demo styleCompPlan 同一套）。
/// 纯值类型，不依赖 SwiftData，可脱离 App 单测。
/// 切换样式只产出模板，是否应用由调用方（保存建模 + 确认清空）决定。
enum FridgeStylePlan {

    /// 一个柜内层
    struct ShelfPlan: Hashable {
        let name: String
        let note: String
        init(_ name: String, _ note: String = "") {
            self.name = name
            self.note = note
        }
    }

    /// 一扇门及其门格
    struct DoorPlan: Hashable {
        let name: String
        let side: DoorSide
        let hinge: HingeDirection
        let shelves: [ShelfPlan]
        init(_ name: String, _ side: DoorSide, _ hinge: HingeDirection, _ bins: [ShelfPlan]) {
            self.name = name
            self.side = side
            self.hinge = hinge
            self.shelves = bins
        }
    }

    /// 一个间室
    struct CompartmentPlan: Hashable {
        let name: String
        let type: CompartmentType
        let temperature: String
        let shelves: [ShelfPlan]
        let doors: [DoorPlan]
        init(_ name: String, _ type: CompartmentType, _ temperature: String,
             _ shelves: [ShelfPlan], _ doors: [DoorPlan] = []) {
            self.name = name
            self.type = type
            self.temperature = temperature
            self.shelves = shelves
            self.doors = doors
        }
    }

    /// 按门型生成真实构造的分区模板。
    /// nil 表示「自定义」——沿用用户当前分区，不重建。
    static func plan(for style: FridgeStyle) -> [CompartmentPlan]? {
        switch style {
        case .single:
            return [
                CompartmentPlan("冷藏室", .fridge, "2~6°C",
                                [ShelfPlan("上层", "熟食/开封"),
                                 ShelfPlan("下层", "生鲜"),
                                 ShelfPlan("果蔬盒", "蔬果保鲜")],
                                [DoorPlan("主门", .single, .left,
                                          [ShelfPlan("上门格"), ShelfPlan("下门格")])])
            ]
        case .double:
            return [
                CompartmentPlan("冷藏室", .fridge, "2~6°C",
                                [ShelfPlan("上层", "熟食/开封"),
                                 ShelfPlan("中层", "奶制品/蛋类"),
                                 ShelfPlan("下层", "生鲜"),
                                 ShelfPlan("果蔬抽屉", "蔬果保鲜")],
                                [DoorPlan("冷藏门", .single, .left,
                                          [ShelfPlan("上门格"), ShelfPlan("中门格"), ShelfPlan("下门格")])]),
                CompartmentPlan("冷冻室", .freezer, "-18°C",
                                [ShelfPlan("冷冻上层", "速冻/面点"),
                                 ShelfPlan("冷冻下层", "肉类长期")])
            ]
        case .three:
            return [
                CompartmentPlan("冷藏室", .fridge, "2~6°C",
                                [ShelfPlan("上层", "熟食/开封"),
                                 ShelfPlan("中层", "奶制品/蛋类"),
                                 ShelfPlan("果蔬抽屉", "蔬果保鲜")],
                                [DoorPlan("冷藏门", .single, .left,
                                          [ShelfPlan("上门格"), ShelfPlan("下门格")])]),
                CompartmentPlan("变温室", .variable, "-18~8°C",
                                [ShelfPlan("变温抽屉", "可切冷藏/零度/软冻/冷冻")]),
                CompartmentPlan("冷冻室", .freezer, "-18°C",
                                [ShelfPlan("冷冻上层", "速冻/面点"),
                                 ShelfPlan("冷冻中层", "包装食品"),
                                 ShelfPlan("冷冻下层", "肉类长期")])
            ]
        case .sideBySide:
            return [
                CompartmentPlan("冷藏室（右）", .fridge, "2~6°C",
                                [ShelfPlan("第1层"), ShelfPlan("第2层"),
                                 ShelfPlan("第3层"), ShelfPlan("果蔬抽屉")],
                                [DoorPlan("右门", .right, .right,
                                          [ShelfPlan("上门格"), ShelfPlan("中门格"), ShelfPlan("下门格")])]),
                CompartmentPlan("冷冻室（左）", .freezer, "-18°C",
                                [ShelfPlan("冷冻层架"), ShelfPlan("冷冻抽屉")],
                                [DoorPlan("左门", .left, .left,
                                          [ShelfPlan("上门格"), ShelfPlan("下门格")])])
            ]
        case .four:
            return [
                CompartmentPlan("冷藏室", .fridge, "2~6°C",
                                [ShelfPlan("第1层"), ShelfPlan("第2层"),
                                 ShelfPlan("第3层"), ShelfPlan("果蔬抽屉", "高湿区")],
                                [DoorPlan("左上门", .left, .left,
                                          [ShelfPlan("上门格"), ShelfPlan("下门格")]),
                                 DoorPlan("右上门", .right, .right,
                                          [ShelfPlan("上门格"), ShelfPlan("下门格")])]),
                CompartmentPlan("变温抽屉", .variable, "-18~8°C",
                                [ShelfPlan("变温抽屉", "母婴/干货/零度/生鲜")]),
                CompartmentPlan("冷冻室", .freezer, "-18°C",
                                [ShelfPlan("左下抽屉"), ShelfPlan("右下抽屉")])
            ]
        case .french:
            return [
                CompartmentPlan("冷藏室", .fridge, "2~6°C",
                                [ShelfPlan("第1层"), ShelfPlan("第2层"),
                                 ShelfPlan("第3层"), ShelfPlan("果蔬保湿抽屉")],
                                [DoorPlan("左上门", .left, .left,
                                          [ShelfPlan("上门格"), ShelfPlan("下门格")]),
                                 DoorPlan("右上门", .right, .right,
                                          [ShelfPlan("上门格"), ShelfPlan("下门格")])]),
                CompartmentPlan("变温抽屉", .variable, "-3~4°C",
                                [ShelfPlan("变温区", "软冷冻/零度/冷藏")]),
                CompartmentPlan("冷冻室", .freezer, "-18°C",
                                [ShelfPlan("冷冻大抽屉（上）", "成品/速冻"),
                                 ShelfPlan("冷冻大抽屉（下）", "大块肉鱼")])
            ]
        case .japanese:
            return [
                CompartmentPlan("冷藏室", .fridge, "2~6°C",
                                [ShelfPlan("第1层"), ShelfPlan("第2层"),
                                 ShelfPlan("第3层"), ShelfPlan("真空冰温抽屉", "-1~1°C")],
                                [DoorPlan("冷藏左门", .left, .left,
                                          [ShelfPlan("上门格"), ShelfPlan("中门格"), ShelfPlan("下门格")]),
                                 DoorPlan("冷藏右门", .right, .right,
                                          [ShelfPlan("上门格"), ShelfPlan("中门格"), ShelfPlan("下门格")])]),
                CompartmentPlan("制冰室", .freezer, "-18°C", [ShelfPlan("储冰盒")]),
                CompartmentPlan("上部冷冻室", .freezer, "-18°C", [ShelfPlan("急速冷冻托盘")]),
                CompartmentPlan("下部冷冻室", .freezer, "-18°C",
                                [ShelfPlan("冷冻上抽屉"), ShelfPlan("冷冻中抽屉"), ShelfPlan("冷冻下抽屉")]),
                CompartmentPlan("果蔬室", .crisper, "3~8°C",
                                [ShelfPlan("蔬果双层抽屉", "高湿休眠保鲜")])
            ]
        case .custom:
            return nil
        }
    }

    /// 新增门格时沿用「上/中/下」命名，第三格插到「下门格」之前。
    static func nextDoorShelfName(existing: [String]) -> (name: String, insertAt: Int) {
        if existing.isEmpty { return ("上门格", 0) }
        if existing.count == 1 { return ("下门格", 1) }
        if existing.contains("上门格"), existing.contains("下门格"), !existing.contains("中门格") {
            return ("中门格", existing.firstIndex(of: "下门格") ?? existing.count)
        }
        return ("第\(existing.count + 1)格", existing.count)
    }
}
