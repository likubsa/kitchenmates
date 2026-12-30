import SwiftUI
import SwiftData

// MARK: - 冰箱页

struct FridgeView: View {
    @Environment(KitchenStore.self) private var store
    @State private var draggingItem: FoodItem?
    @State private var dropTargetShelf: Shelf?

    var body: some View {
        @Bindable var store = store

        ScrollView {
            VStack(spacing: 16) {
                if !store.pendingReminders.isEmpty {
                    reminderStrip
                }

                // 门格二级页优先；其次单层视图；默认关门外观
                if let page = store.doorPage {
                    DoorDetailView(comp: page.comp, door: page.door,
                                   draggingItem: $draggingItem, dropTarget: $dropTargetShelf)
                } else if let open = store.openCompartment {
                    singleLayerView(open)
                } else if store.compartments.isEmpty {
                    emptyState
                } else {
                    FridgeExteriorView()
                }

                HintBanner(
                    icon: "hand.draw",
                    text: store.doorPage != nil
                        ? "门格里通常是饮料、酱料、鸡蛋这类高频取放的东西。点食材可改数量、换层或删除。"
                        : store.openCompartment != nil
                        ? "点层标题右侧箭头可单独收起某层；拖动食材可换层。门格请从冰箱外观上单独点开。"
                        : "点冰箱上任意一扇门的门格，可单独查看那一格；点间室名称查看柜内分层。"
                )

            }
            .padding(.horizontal, 18)
            .padding(.top, 4)
            .padding(.bottom, 24)
        }
        .background(Theme.bg)
        .navigationTitle("我的冰箱")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            // 与 Demo 第八轮一致：带文字的工具胶囊，角标放胶囊内不遮挡图标
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    store.showingCheckin = store.pendingReminders.first?.kind ?? .fridge
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "bell")
                        Text("盘点")
                        if !store.pendingReminders.isEmpty {
                            Text("\(store.pendingReminders.count)")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1)
                                .background(Capsule().fill(Theme.danger))
                        }
                    }
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Theme.ink2)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(Theme.surface))
                    .overlay(Capsule().stroke(Theme.line, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("盘点提醒")
            }
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 6) {
                    Button {
                        store.showingConsume = true
                    } label: {
                        Label("消耗", systemImage: "fork.knife")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(Theme.accent))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("快速消耗")

                    Button {
                        store.showingManualEditor = true
                    } label: {
                        Label("建模", systemImage: "square.3.layers.3d")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(Theme.accent))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("建模")
                }
            }
        }
        .sheet(isPresented: $store.showingModelSheet) {
            ModelingSheet()
        }
        .sheet(item: $store.showingItemEditor) { item in
            FoodItemEditorSheet(item: item)
        }
        .sheet(item: $store.showingAddItemTo) { shelf in
            AddFoodItemSheet(shelf: shelf)
        }
        .sheet(item: $store.showingCheckin) { kind in
            CheckinView(kind: kind)
        }
    }

    // MARK: 周期盘点提醒条

    private var reminderStrip: some View {
        let worst = store.pendingReminders[0]
        let urgent = worst.daysLeft < 0

        return Button {
            store.showingCheckin = worst.kind
        } label: {
            HStack(spacing: 11) {
                ZStack {
                    Circle()
                        .fill(urgent ? Theme.danger : Theme.warning)
                        .frame(width: 30, height: 30)
                    Image(systemName: "bell.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(.white)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(urgent ? "该盘点\(worst.kind.displayName)了" : worst.daysLeft == 0 ? "今天该盘点了" : "明天该盘点了")
                        .font(.system(size: 13.5, weight: .bold))
                        .foregroundStyle(urgent ? Theme.danger : Color(hex: "9A6A22"))
                    Text(store.pendingReminders.map { $0.kind.displayName }.joined(separator: "、")
                         + " 待更新 · 上次更新于 " + Self.relFormatter.localizedString(for: worst.lastCheckedAt, relativeTo: Date()))
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.ink2)
                        .lineLimit(2)
                }

                Spacer(minLength: 0)

                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.muted)
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(urgent ? Theme.dangerSoft : Theme.warningSoft)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(urgent ? Color(hex: "F0CFC9") : Color(hex: "EDD6AE"), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    /// 单层视图：带「返回」关上这层，层板可单独折叠
    private func singleLayerView(_ comp: FridgeCompartment) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Button {
                    store.editingTemperatureFor = comp
                } label: {
                    HStack(spacing: 4) {
                        Text(comp.name).font(.system(size: 17, weight: .bold))
                        Image(systemName: "pencil").font(.system(size: 10))
                    }
                }
                .buttonStyle(.plain)
                .foregroundStyle(Theme.ink)

                Button {
                    store.closeCompartment()
                } label: {
                    HStack(spacing: 2) {
                        Image(systemName: "chevron.left").font(.system(size: 10, weight: .semibold))
                        Text("返回").font(.system(size: 11, weight: .semibold))
                    }
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(Capsule().fill(Color.white.opacity(0.9)))
                    .overlay(Capsule().strokeBorder(Theme.line, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .foregroundStyle(Theme.ink2)

                Spacer()
                Text("\(comp.temperatureRange) · \(comp.shelves.filter { $0.door == nil }.count)层")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.muted)
            }

            // 只渲染柜内层；门格 shelf 也挂着 compartment，必须按 door == nil 过滤，
            // 否则打开冷藏室会把 3 个门格一起显示出来（门格应单独从外观点开）
            ForEach(comp.shelves.filter { $0.door == nil }.sorted { $0.sortOrder < $1.sortOrder }) { shelf in
                FoldableShelfView(shelf: shelf,
                                  collapsed: store.collapsedShelfIDs.contains(shelf.uuid),
                                  draggingItem: $draggingItem,
                                  dropTarget: $dropTargetShelf)
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(comp.type.isFrozen ? Color(hex: "F2F8FB") : Color(hex: "FAFCFD"))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(comp.type.isFrozen ? Color(hex: "B4CBDA") : Color(hex: "C3D3DE"), lineWidth: 1)
        )
    }

    private static let relFormatter: RelativeDateTimeFormatter = {
        let f = RelativeDateTimeFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.unitsStyle = .short
        return f
    }()

    private var emptyState: some View {
        VStack(spacing: 14) {
            Image(systemName: "refrigerator")
                .font(.system(size: 40, weight: .light))
                .foregroundStyle(Theme.muted)
            Text("还没有冰箱空间")
                .font(.headline)
            Text("拍照识别或手动创建，开始记录你的冰箱")
                .font(.system(size: 13))
                .foregroundStyle(Theme.muted)
            Button("开始建模") { store.showingModelSheet = true }
                .buttonStyle(.borderedProminent)
                .tint(Theme.accent)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 48)
        .card()
    }

}

// MARK: - 分区视图

struct CompartmentView: View {
    @Environment(KitchenStore.self) private var store
    let compartment: FridgeCompartment
    @Binding var draggingItem: FoodItem?
    @Binding var dropTarget: Shelf?
    /// 折叠状态：空层默认收起，让一屏能看到更多分区；有货层始终显示。
    @State private var showEmptyShelves = false
    @State private var collapsed = false

    private var nonEmptyShelves: [Shelf] {
        compartment.shelves.sorted { $0.sortOrder < $1.sortOrder }
            .filter { showEmptyShelves || !store.items(in: $0).isEmpty }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label(compartment.name, systemImage: compartment.type == .freezer ? "snowflake" : "thermometer.medium")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Color(hex: "5A7789"))
                Spacer()
                Button {
                    store.editingTemperatureFor = compartment
                } label: {
                    Text(compartment.temperatureRange)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Theme.cold)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(Theme.coldSoft))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("修改\(compartment.name)温度")
                Text("\(slotCount)位")
                    .font(.system(size: 11))
                    .foregroundStyle(Color(hex: "8AA3B3"))
                Button {
                    withAnimation(.easeOut(duration: 0.18)) { collapsed.toggle() }
                } label: {
                    Image(systemName: collapsed ? "chevron.down" : "chevron.up")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Color(hex: "8AA3B3"))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(collapsed ? "展开\(compartment.name)" : "收起\(compartment.name)")
            }

            if !collapsed {
                // 柜内层 + 门储物格 两列；空层默认隐藏
                HStack(alignment: .top, spacing: 8) {
                    VStack(spacing: 7) {
                        ForEach(nonEmptyShelves) { shelf in
                            ShelfView(shelf: shelf,
                                      compartment: compartment,
                                      draggingItem: $draggingItem,
                                      dropTarget: $dropTarget)
                        }
                        if compartment.shelves.contains(where: { store.items(in: $0).isEmpty }) {
                            Button {
                                showEmptyShelves.toggle()
                            } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: showEmptyShelves ? "eye.slash" : "eye")
                                    Text(showEmptyShelves ? "隐藏空层" : "显示空层（\(compartment.shelves.filter { store.items(in: $0).isEmpty }.count)）")
                                }
                                .font(.system(size: 10.5))
                                .foregroundStyle(Color(hex: "8FA5B4"))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    if !compartment.doors.isEmpty {
                        VStack(spacing: 7) {
                            ForEach(compartment.doors.sorted { $0.sortOrder < $1.sortOrder }) { door in
                                DoorView(door: door,
                                         draggingItem: $draggingItem,
                                         dropTarget: $dropTarget)
                            }
                        }
                        .frame(width: 96)
                    }
                }
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(compartment.type == .freezer
                      ? LinearGradient(colors: [Color(hex: "F2F8FB"), Color(hex: "DFECF3")],
                                       startPoint: .top, endPoint: .bottom)
                      : LinearGradient(colors: [Color(hex: "FAFCFD"), Color(hex: "EDF3F8")],
                                       startPoint: .top, endPoint: .bottom))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(compartment.type == .freezer
                              ? Color(hex: "B4CBDA") : Color(hex: "C3D3DE"), lineWidth: 1)
        )
    }

    /// 全部储物位数量：柜内层 + 各门的门格
    private var slotCount: Int {
        compartment.shelves.count
            + compartment.doors.reduce(0) { $0 + $1.shelves.count }
    }
}

// MARK: - 门储物格视图

/// 冰箱门（冷藏门 / 冷冻门）及其门格。
///
/// 门格与柜内层一样可放食材，但温度波动更大 —— 奶制品与开封调味品放这里要留意保质期。
struct DoorView: View {
    @Environment(KitchenStore.self) private var store
    let door: FridgeDoor
    @Binding var draggingItem: FoodItem?
    @Binding var dropTarget: Shelf?

    private var totalItems: Int {
        door.shelves.reduce(0) { $0 + store.items(in: $1).count }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 4) {
                Image(systemName: "door.left.hand.open")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Color(hex: "4A6B80"))
                Text(door.name)
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundStyle(Color(hex: "4A6B80"))
                    .lineLimit(1)
                Spacer(minLength: 0)
                Text("\(totalItems)件")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(Color(hex: "8AA3B3"))
            }
            .padding(.leading, 4)

            ForEach(door.shelves.sorted { $0.sortOrder < $1.sortOrder }) { shelf in
                DoorShelfView(shelf: shelf,
                              door: door,
                              draggingItem: $draggingItem,
                              dropTarget: $dropTarget)
            }
        }
        .padding(6)
        .background(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(LinearGradient(colors: [Color(hex: "FBFDFE"), Color(hex: "DCE8F0")],
                                     startPoint: .top, endPoint: .bottom))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .strokeBorder(Color(hex: "B4C9D8"), lineWidth: 1)
        )
    }
}

/// 单个门格
struct DoorShelfView: View {
    @Environment(KitchenStore.self) private var store
    let shelf: Shelf
    let door: FridgeDoor
    @Binding var draggingItem: FoodItem?
    @Binding var dropTarget: Shelf?

    private var items: [FoodItem] { store.items(in: shelf) }
    private var isTarget: Bool { dropTarget?.uuid == shelf.uuid }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 3) {
                Circle().fill(Color(hex: "7E96A6")).frame(width: 3, height: 3)
                Text(shelf.name)
                    .font(.system(size: 8.5, weight: .semibold))
                    .foregroundStyle(Color(hex: "7E96A6"))
                    .lineLimit(1)
                Spacer(minLength: 0)
                Button {
                    store.showingAddItemTo = shelf
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(Color(hex: "9FB4C2"))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("向\(shelf.name)添加食材")
            }

            if items.isEmpty {
                Text("空")
                    .font(.system(size: 9))
                    .foregroundStyle(Color(hex: "A8BECB"))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 4)
            } else {
                // 竖排「瓶罐」布局，模拟门格里的实际观感
                HStack(alignment: .top, spacing: 3) {
                    ForEach(items) { item in
                        DoorItemChip(item: item)
                            .onDrag {
                                draggingItem = item
                                return NSItemProvider(object: item.name as NSString)
                            }
                    }
                }
            }
        }
        .padding(5)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(isTarget ? Color(hex: "FFF6F1") : Color.white.opacity(0.92))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(isTarget ? Theme.accent : Color(hex: "CBDCE6"),
                              style: StrokeStyle(lineWidth: isTarget ? 1.5 : 1, dash: isTarget ? [] : [3, 2]))
        )
        .onDrop(of: [.text], delegate: ShelfDropDelegate(
            shelf: shelf, store: store,
            draggingItem: $draggingItem,
            dropTarget: $dropTarget
        ))
    }
}

/// 门格里的竖排食材小卡
struct DoorItemChip: View {
    @Environment(KitchenStore.self) private var store
    let item: FoodItem

    var body: some View {
        VStack(spacing: 2) {
            FoodBadge(text: item.name, color: Color(hex: item.category.hexColor), size: 21)
            Text(item.name)
                .font(.system(size: 8.5, weight: .semibold))
                .foregroundStyle(Theme.ink)
                .lineLimit(1)
                .frame(maxWidth: 34)
            if item.quantity > 0 {
                Text("\(Int(item.quantity))\(item.unit)")
                    .font(.system(size: 8))
                    .foregroundStyle(Theme.muted)
                    .lineLimit(1)
            }
            if item.isExpired || item.isExpiringSoon {
                Image(systemName: item.isExpired ? "xmark.circle.fill" : "exclamationmark.triangle.fill")
                    .font(.system(size: 8))
                    .foregroundStyle(item.isExpired ? Theme.danger : Color(hex: "E8A85C"))
            }
        }
        .padding(.vertical, 3)
        .padding(.horizontal, 2)
        .frame(maxWidth: 36)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(item.isExpired ? Color(hex: "FDF1EF")
                      : item.isExpiringSoon ? Color(hex: "FFF8EE") : Theme.surface)
        )
        .contentShape(Rectangle())
        .onTapGesture { store.showingItemEditor = item }
    }
}

// MARK: - 层视图（支持拖拽落点）

struct ShelfView: View {
    @Environment(KitchenStore.self) private var store
    let shelf: Shelf
    let compartment: FridgeCompartment
    @Binding var draggingItem: FoodItem?
    @Binding var dropTarget: Shelf?

    private var items: [FoodItem] { store.items(in: shelf) }
    private var isTarget: Bool { dropTarget?.uuid == shelf.uuid }

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 5) {
                Circle().fill(Color(hex: "A8BECB")).frame(width: 4, height: 4)
                Text(shelf.name)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Color(hex: "8FA5B4"))
                if !shelf.note.isEmpty {
                    Text("· \(shelf.note)")
                        .font(.system(size: 10))
                        .foregroundStyle(Color(hex: "A8BECB"))
                }
                Spacer()
                // 独立的添加按钮：避免与点击食材卡片（打开编辑）的点击事件冲突
                Button {
                    store.showingAddItemTo = shelf
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(Color(hex: "8FA5B4"))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("向\(shelf.name)添加食材")
            }

            if items.isEmpty {
                HStack(spacing: 5) {
                    Image(systemName: "square.grid.2x2")
                    Text("拖动食材到此处，或点 ＋ 添加")
                }
                .font(.system(size: 11))
                .foregroundStyle(Color(hex: "A8BECB"))
                .padding(.vertical, 6)
            } else {
                // 紧凑布局：每行 4 个，食品名与数量同排展示，减少纵向占用
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(Array(items.chunked(into: 4).enumerated()), id: \.offset) { _, row in
                        HStack(spacing: 4) {
                            ForEach(row) { item in
                                ShelfItemChip(item: item)
                                    .onDrag {
                                        draggingItem = item
                                        return NSItemProvider(object: item.name as NSString)
                                    }
                            }
                        }
                    }
                }
            }
        }
        .padding(9)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(isTarget ? Color(hex: "FFF6F1") : Color.white.opacity(0.9))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(isTarget ? Theme.accent : Color(hex: "D3DEE6"),
                              style: StrokeStyle(lineWidth: isTarget ? 1.5 : 1, dash: isTarget ? [] : [4, 3]))
        )
        .onDrop(of: [.text], delegate: ShelfDropDelegate(
            shelf: shelf, store: store,
            draggingItem: $draggingItem,
            dropTarget: $dropTarget
        ))
    }
}

// MARK: - 拖拽落点代理

struct ShelfDropDelegate: DropDelegate {
    let shelf: Shelf
    /// 不能在这里用 @Environment：DropDelegate 不是 View，SwiftUI 不会注入环境，
    /// 运行时访问 store 会崩溃。必须由调用方显式传入。
    let store: KitchenStore
    @Binding var draggingItem: FoodItem?
    @Binding var dropTarget: Shelf?

    func dropEntered(info: DropInfo) {
        dropTarget = shelf
    }

    func dropExited(info: DropInfo) {
        if dropTarget?.uuid == shelf.uuid { dropTarget = nil }
    }

    func performDrop(info: DropInfo) -> Bool {
        guard let item = draggingItem, item.shelf?.uuid != shelf.uuid else {
            draggingItem = nil
            dropTarget = nil
            return false
        }
        // 先结束拖拽状态，再在下一轮主队列写 SwiftData，避免拖拽会话与视图重建重叠导致崩溃
        draggingItem = nil
        dropTarget = nil
        DispatchQueue.main.async {
            store.move(item: item, to: shelf)
        }
        return true
    }
}

// MARK: - 食材卡片（层内）

struct ShelfItemChip: View {
    @Environment(KitchenStore.self) private var store
    let item: FoodItem
    @State private var isPressed = false
    @State private var showingDeleteConfirm = false

    var body: some View {
        VStack(spacing: 3) {
            ZStack(alignment: .topTrailing) {
                FoodBadge(text: item.name, color: Color(hex: item.category.hexColor), size: 26)
                // 一键删除 ×（与 Demo 一致：需二次确认，避免误删）
                Button {
                    showingDeleteConfirm = true
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Theme.muted)
                        .background(Circle().fill(.white).frame(width: 14, height: 14))
                }
                .buttonStyle(.plain)
                .offset(x: -8, y: -8)
                .accessibilityLabel("删除\(item.name)")

                if item.isExpired || item.isExpiringSoon {
                    // 临期/过期角标：加白底衬、放大、外移，避免贴住图标看不清
                    Image(systemName: item.isExpired ? "xmark.circle.fill" : "exclamationmark.triangle.fill")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(item.isExpired ? Theme.danger : Color(hex: "D98A22"))
                        .background(Circle().fill(.white).frame(width: 14, height: 14))
                        .offset(x: 8, y: -8)
                }
            }
            Text(item.name)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(Theme.ink)
                .lineLimit(1)
                .frame(maxWidth: .infinity)
            if item.quantity > 0 {
                Text("\(Int(item.quantity))\(item.unit)")
                    .font(.system(size: 9))
                    .foregroundStyle(Theme.muted)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 5)
        .padding(.horizontal, 2)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(item.isExpired ? Color(hex: "FDF1EF")
                      : item.isExpiringSoon ? Color(hex: "FFF8EE") : Theme.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .strokeBorder(item.isExpired ? Color(hex: "D97A6E")
                              : item.isExpiringSoon ? Color(hex: "E8A85C") : Theme.line, lineWidth: 1)
        )
        .scaleEffect(isPressed ? 0.94 : 1)
        .onTapGesture {
            store.showingItemEditor = item
        }
        .alert("删除「\(item.name)」？", isPresented: $showingDeleteConfirm) {
            Button("取消", role: .cancel) {}
            Button("删除", role: .destructive) {
                store.delete(item: item)
                store.flash("已删除「\(item.name)」")
            }
        } message: {
            Text("删除后不可恢复，该食材将不再参与推荐。")
        }
    }
}

// MARK: - 临期行

struct FoodItemRow: View {
    @Environment(KitchenStore.self) private var store
    let item: FoodItem
    /// 自定义点击动作；不传时走全局食材编辑弹窗
    var onTap: (() -> Void)? = nil

    var body: some View {
        HStack(spacing: 11) {
            FoodBadge(text: item.name, color: Color(hex: item.category.hexColor), size: 30)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.name)
                    .font(.system(size: 14, weight: .semibold))
                Text(item.expiryDescription)
                    .font(.system(size: 11.5))
                    .foregroundStyle(Theme.muted)
            }
            Spacer()
            Text(item.isExpired ? "过期" : "临期")
                .font(.system(size: 10.5, weight: .semibold))
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(
                    Capsule().fill(item.isExpired ? Color(hex: "FBE8E5") : Color(hex: "FCF0DF"))
                )
                .foregroundStyle(item.isExpired ? Color(hex: "A6493D") : Color(hex: "9A6A22"))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .card(padding: 0)
        .contentShape(Rectangle())
        .onTapGesture {
            if let onTap { onTap() }
            else { store.showingItemEditor = item }
        }
    }
}

extension FoodItem {
    var expiryDescription: String {
        let shelfName = shelf.map { "\($0.compartment?.name ?? "") · \($0.name)" } ?? "未指定位置"
        if isExpired { return "已过期 \(abs(remainingDays)) 天 · \(shelfName)" }
        return "还剩 \(remainingDays) 天 · \(shelfName)"
    }
}

// MARK: - 数组分块工具

extension Array {
    /// 将数组按固定大小分块，用于层内物品的换行布局
    func chunked(into size: Int) -> [[Element]] {
        guard size > 0 else { return [self] }
        return stride(from: 0, to: count, by: size).map {
            Array(self[$0..<Swift.min($0 + size, count)])
        }
    }
}

// MARK: - 通知名

extension Notification.Name {
    static let addItemToShelf = Notification.Name("KitchenMate.addItemToShelf")
}

// MARK: - 关门外观（第十一轮）

/// 冰箱关门外观：每个间室一张卡，卡上直接放门入口（一扇门一格）。
/// 点间室名打开单层；点门格进入二级页。样式标签可点进建模。
struct FridgeExteriorView: View {
    @Environment(KitchenStore.self) private var store
    @State private var showingExpiring = false

    private var comps: [FridgeCompartment] {
        store.compartments.sorted { $0.sortOrder < $1.sortOrder }
    }

    private var expiringCount: Int { store.expiringItems.count }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // 冰箱名 + 临期胶囊（Demo 第八轮：临期从列表改成标题行按钮）
            HStack(spacing: 8) {
                HStack(spacing: 5) {
                    Image(systemName: "refrigerator").font(.system(size: 13))
                    TextField("冰箱名称", text: Binding(
                        get: { store.fridgeName },
                        set: { store.fridgeName = $0 }
                    ))
                    .font(.system(size: 16, weight: .bold))
                    .textFieldStyle(.plain)
                    .frame(maxWidth: 140)
                }
                Spacer()
                Button {
                    showingExpiring = true
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "clock")
                        Text("临期")
                        if expiringCount > 0 {
                            Text("\(expiringCount)")
                                .fontWeight(.bold)
                        }
                    }
                    .font(.system(size: 10.5, weight: .semibold))
                    .padding(.horizontal, 9).padding(.vertical, 5)
                    .background(Capsule().fill(expiringCount > 0 ? Color(hex: "FDF0E3") : Color.white.opacity(0.8)))
                    .foregroundStyle(expiringCount > 0 ? Color(hex: "B4512C") : Theme.muted)
                    .overlay(Capsule().strokeBorder(expiringCount > 0 ? Color(hex: "E8C9A8") : Theme.line, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }

            // 立体冰箱外壳：只显示间室卡片，不再重复样式/间室/件数标注
            VStack(alignment: .leading, spacing: 9) {
                // 对开门横向排布，其余纵向
                if store.fridgeStyle.isSideBySide {
                    HStack(spacing: 8) {
                        ForEach(comps) { comp in exteriorCard(comp) }
                    }
                } else {
                    ForEach(comps) { comp in exteriorCard(comp) }
                }
            }
            .padding(11)
            .background(
                LinearGradient(colors: [Color(hex: "EAF1F6"), Color(hex: "CFDCE6")],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Color(hex: "C6D4DE"), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .shadow(color: Color.black.opacity(0.06), radius: 8, y: 4)
        }
        .sheet(isPresented: $showingExpiring) {
            ExpiringSheet()
        }
    }

    private func exteriorCard(_ comp: FridgeCompartment) -> some View {
        let total = comp.allStorageSlots.reduce(0) { $0 + store.items(in: $1.shelf).count }
        let doors = comp.doors.filter { !$0.shelves.isEmpty }.sorted { $0.sortOrder < $1.sortOrder }
        return VStack(alignment: .leading, spacing: 8) {
            // 整块头部都是打开入口：名称 + 温度 + 件数 + 明确的「点开查看」提示
            Button {
                store.open(compartment: comp)
            } label: {
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 6) {
                        Text(comp.name).font(.system(size: 17, weight: .bold))
                        if comp.type.isFrozen {
                            Image(systemName: "snowflake").font(.system(size: 11)).foregroundStyle(.blue)
                        }
                        Spacer(minLength: 0)
                        // 强提醒：整行可点的视觉提示
                        HStack(spacing: 2) {
                            Text("点开查看").font(.system(size: 10, weight: .semibold))
                            Image(systemName: "chevron.right").font(.system(size: 9, weight: .semibold))
                        }
                        .foregroundStyle(Theme.accent)
                        .padding(.horizontal, 7).padding(.vertical, 3)
                        .background(Capsule().fill(Theme.accent.opacity(0.10)))
                    }
                    HStack(spacing: 8) {
                        Text(comp.temperatureRange)
                            .font(.system(size: 11, weight: .semibold)).foregroundStyle(Color(hex: "8A7A62"))
                        Text("\(total) 件 · \(comp.type.displayName)")
                            .font(.system(size: 10)).foregroundStyle(Theme.muted)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .foregroundStyle(Theme.ink)

            // 一扇门一格：左右门横向并排
            if !doors.isEmpty {
                HStack(spacing: 5) {
                    ForEach(doors) { door in
                        let n = door.shelves.reduce(0) { $0 + store.items(in: $1).count }
                        Button {
                            store.openDoorPage(comp: comp, door: door)
                        } label: {
                            HStack(spacing: 3) {
                                Image(systemName: "door.left.hand.open").font(.system(size: 10))
                                Text(door.name).font(.system(size: 12, weight: .semibold))
                                Spacer(minLength: 0)
                                Text(n > 0 ? "\(n) 件" : "空")
                                    .font(.system(size: 9, weight: .bold))
                                    .padding(.horizontal, 5).padding(.vertical, 1)
                                    .background(Capsule().fill(n > 0 ? Color(hex: "7E96A6") : Color(hex: "E7EAE8")))
                                    .foregroundStyle(n > 0 ? .white : Color(hex: "8A9490"))
                            }
                            .padding(.horizontal, 7).padding(.vertical, 5)
                            .background(
                                RoundedRectangle(cornerRadius: 7)
                                    .fill(door.side == .right ? Color(hex: "FDF8F7") : Color(hex: "F8FBFD"))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 7)
                                    .strokeBorder(door.side == .right ? Color(hex: "DFCCC8") : Color(hex: "C8D7E1"), lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(door.side == .right ? Color(hex: "8F5A52") : Color(hex: "4A6B80"))
                    }
                }
            }
        }
        .padding(11)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(comp.type.isFrozen
                      ? LinearGradient(colors: [Color(hex: "F2F7FB"), Color(hex: "E2ECF4")], startPoint: .top, endPoint: .bottom)
                      : LinearGradient(colors: [Color.white, Color(hex: "F0EEE8")], startPoint: .top, endPoint: .bottom))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(comp.type.isFrozen ? Color(hex: "C6D6E4") : Color(hex: "D5CFC3"), lineWidth: 1)
        )
        .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .onTapGesture {
            // 卡片空白处也能打开该层；门格按钮是子视图，点击优先走它自己的动作
            store.open(compartment: comp)
        }
    }
}

/// 单层视图中可单独折叠的层板
struct FoldableShelfView: View {
    @Environment(KitchenStore.self) private var store
    let shelf: Shelf
    let collapsed: Bool
    @Binding var draggingItem: FoodItem?
    @Binding var dropTarget: Shelf?

    private var items: [FoodItem] { store.items(in: shelf) }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 5) {
                // 层号徽标：对应从上到下的真实层板
                Text("\(shelf.sortOrder + 1)")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 16, height: 16)
                    .background(Capsule().fill(Color(hex: "7E96A6")))
                Text(shelf.name).font(.system(size: 13, weight: .semibold))
                if !shelf.note.isEmpty {
                    Text("· \(shelf.note)").font(.system(size: 10)).foregroundStyle(Theme.muted)
                }
                Spacer()
                Text("\(items.count)件").font(.system(size: 10)).foregroundStyle(Theme.muted)
                Button {
                    store.toggleCollapse(shelf: shelf)
                } label: {
                    Image(systemName: collapsed ? "chevron.down" : "chevron.up")
                        .font(.system(size: 10, weight: .semibold))
                        .frame(width: 18, height: 18)
                        .background(Capsule().fill(Color.white))
                }
                .buttonStyle(.plain)
                .foregroundStyle(Theme.ink2)
                .accessibilityLabel(collapsed ? "展开这一层" : "收起这一层")
            }
            .foregroundStyle(Theme.ink2)

            if !collapsed {
                if items.isEmpty {
                    Text("拖动食材到此处 / 点击层添加")
                        .font(.system(size: 11)).foregroundStyle(Theme.muted)
                        .frame(maxWidth: .infinity).padding(.vertical, 5)
                        .onTapGesture { store.showingAddItemTo = shelf }
                } else {
                    FlowLayout(spacing: 5) {
                        ForEach(items) { item in
                            ShelfItemChip(item: item)
                                .onDrag { draggingItem = item; return NSItemProvider(object: item.uuid.uuidString as NSString) }
                        }
                    }
                }
            }
        }
        .onDrop(of: [.text], delegate: ShelfDropDelegate(
            shelf: shelf, store: store, draggingItem: $draggingItem, dropTarget: $dropTarget))
        .padding(7)
        .background(
            RoundedRectangle(cornerRadius: 9)
                .fill(LinearGradient(colors: [.white, Color(hex: "F0F5F8")], startPoint: .top, endPoint: .bottom))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 9)
                .strokeBorder(dropTarget?.uuid == shelf.uuid ? Theme.accent : Color(hex: "D3DEE6"), lineWidth: dropTarget?.uuid == shelf.uuid ? 2 : 1)
        )
        .onTapGesture { store.showingAddItemTo = shelf }
    }
}

/// 门格二级页：列出该门所有储物格
struct DoorDetailView: View {
    @Environment(KitchenStore.self) private var store
    let comp: FridgeCompartment
    let door: FridgeDoor
    @Binding var draggingItem: FoodItem?
    @Binding var dropTarget: Shelf?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // 返回按钮与标题同一行：醒目胶囊，不再单独占一行
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 8) {
                    Image(systemName: "door.left.hand.open").font(.system(size: 18))
                    Text("\(comp.name) · \(door.name)")
                        .font(.system(size: 18, weight: .bold))
                    Spacer(minLength: 0)
                    Button {
                        store.doorPage = nil
                    } label: {
                        HStack(spacing: 3) {
                            Image(systemName: "chevron.left").font(.system(size: 12, weight: .bold))
                            Text("返回").font(.system(size: 12, weight: .bold))
                        }
                        .padding(.horizontal, 11).padding(.vertical, 6)
                        .background(Capsule().fill(Theme.accent.opacity(0.12)))
                        .foregroundStyle(Theme.accent)
                        .overlay(Capsule().strokeBorder(Theme.accent.opacity(0.35), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("返回\(comp.name)")
                }
                let total = door.shelves.reduce(0) { $0 + store.items(in: $1).count }
                Text("\(door.side.displayName) · \(door.hinge.displayName) · \(door.shelves.count) 个储物格 · \(total) 件食材")
                    .font(.system(size: 12)).foregroundStyle(Theme.muted)
            }

            ForEach(door.shelves.sorted { $0.sortOrder < $1.sortOrder }) { bin in
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 5) {
                        Text("\(bin.sortOrder + 1)").font(.system(size: 9, weight: .bold)).foregroundStyle(.white)
                            .frame(width: 15, height: 15).background(Capsule().fill(Color(hex: "8FA9B8")))
                        Text(bin.name).font(.system(size: 13, weight: .semibold))
                        if !bin.note.isEmpty {
                            Text("· \(bin.note)").font(.system(size: 10)).foregroundStyle(Theme.muted)
                        }
                        Spacer()
                        Text("\(store.items(in: bin).count)件").font(.system(size: 10)).foregroundStyle(Theme.muted)
                        Button { store.showingAddItemTo = bin } label: {
                            Image(systemName: "plus").font(.system(size: 11, weight: .bold))
                                .frame(width: 20, height: 20).background(Capsule().fill(Color(hex: "EDF4F8")))
                        }
                        .buttonStyle(.plain).foregroundStyle(Color(hex: "7E96A6"))
                    }
                    let items = store.items(in: bin)
                    if items.isEmpty {
                        Text("这一格是空的，点右上角 ＋ 添加")
                            .font(.system(size: 10)).foregroundStyle(Theme.muted)
                    } else {
                        FlowLayout(spacing: 5) {
                            ForEach(items) { item in
                                ShelfItemChip(item: item)
                                    .onDrag { draggingItem = item; return NSItemProvider(object: item.uuid.uuidString as NSString) }
                            }
                        }
                    }
                }
                .padding(8)
                .background(RoundedRectangle(cornerRadius: 9).fill(Color(hex: "F8FBFD")))
                .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(Color(hex: "CBDCE6"), lineWidth: 1))
            }
        }
    }
}

// MARK: - 临期详情弹窗（Demo 第八轮：临期按钮化）

struct ExpiringSheet: View {
    @Environment(KitchenStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    /// 点临期行时立即弹出详情，不等外层 sheet 关闭
    @State private var selectedItem: FoodItem?

    private var items: [FoodItem] {
        store.expiringItems.sorted { $0.remainingDays < $1.remainingDays }
    }

    var body: some View {
        NavigationStack {
            List {
                if items.isEmpty {
                    ContentUnavailableView("暂无临期食材 👍",
                                           systemImage: "checkmark.circle",
                                           description: Text("所有食材都在保鲜期内"))
                } else {
                    Section {
                        ForEach(items) { item in
                            FoodItemRow(item: item) { selectedItem = item }
                        }
                    } header: {
                        Text("共 \(items.count) 件 · 建议优先消耗或清理")
                    }
                }
            }
            .navigationTitle("临期 / 过期食物")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
                ToolbarItem(placement: .bottomBar) {
                    Button {
                        dismiss()
                        store.selectedTab = .discover
                    } label: {
                        Label("用这些菜去做菜", systemImage: "sparkles")
                    }
                    .disabled(items.isEmpty)
                }
            }
            // 详情直接在当前 sheet 上弹出，位置和时机符合预期
            .sheet(item: $selectedItem) { item in
                FoodItemEditorSheet(item: item)
            }
        }
    }
}
