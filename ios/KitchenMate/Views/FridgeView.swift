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

                if store.compartments.isEmpty {
                    emptyState
                } else {
                    ForEach(store.compartments) { compartment in
                        CompartmentView(compartment: compartment,
                                        draggingItem: $draggingItem,
                                        dropTarget: $dropTargetShelf)
                    }
                }

                HintBanner(
                    icon: "hand.draw",
                    text: "长按并拖动食材卡片可换层存放，也可以拖进右侧的门储物格；点击卡片可改数量、换层或删除。过期食材标红，临期标橙。"
                )

                expiringSection
            }
            .padding(.horizontal, 18)
            .padding(.top, 4)
            .padding(.bottom, 24)
        }
        .background(Theme.bg)
        .navigationTitle("我的冰箱")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    store.showingModelSheet = true
                } label: {
                    Image(systemName: "square.3.layers.3d")
                }
            }
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    store.showingCheckin = store.pendingReminders.first?.kind ?? .fridge
                } label: {
                    Image(systemName: "bell")
                }
                .badge(store.pendingReminders.count)
                .accessibilityLabel("盘点提醒")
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

    private var expiringSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("临期提醒")
                    .font(.system(size: 16, weight: .bold))
                Spacer()
                if !store.expiringItems.isEmpty {
                    NavigationLink {
                        DiscoverView()
                    } label: {
                        Text("去做菜 →")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Theme.accent)
                    }
                }
            }

            if store.expiringItems.isEmpty {
                Text("暂无临期食材 👍")
                    .font(.system(size: 12.5))
                    .foregroundStyle(Theme.muted)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                    .card()
            } else {
                VStack(spacing: 8) {
                    ForEach(store.expiringItems) { item in
                        FoodItemRow(item: item)
                    }
                }
            }
        }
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
            shelf: shelf,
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
            shelf: shelf,
            draggingItem: $draggingItem,
            dropTarget: $dropTarget
        ))
    }
}

// MARK: - 拖拽落点代理

struct ShelfDropDelegate: DropDelegate {
    let shelf: Shelf
    @Binding var draggingItem: FoodItem?
    @Binding var dropTarget: Shelf?
    @Environment(KitchenStore.self) private var store

    func dropEntered(info: DropInfo) {
        dropTarget = shelf
    }

    func dropExited(info: DropInfo) {
        if dropTarget?.uuid == shelf.uuid { dropTarget = nil }
    }

    func performDrop(info: DropInfo) -> Bool {
        defer { draggingItem = nil; dropTarget = nil }
        guard let item = draggingItem, item.shelf?.uuid != shelf.uuid else { return false }
        store.move(item: item, to: shelf)
        return true
    }
}

// MARK: - 食材卡片（层内）

struct ShelfItemChip: View {
    @Environment(KitchenStore.self) private var store
    let item: FoodItem
    @State private var isPressed = false

    var body: some View {
        VStack(spacing: 3) {
            ZStack(alignment: .topTrailing) {
                FoodBadge(text: item.name, color: Color(hex: item.category.hexColor), size: 26)
                if item.isExpired {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 9))
                        .foregroundStyle(Theme.danger)
                        .offset(x: 3, y: -3)
                } else if item.isExpiringSoon {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 8))
                        .foregroundStyle(Color(hex: "E8A85C"))
                        .offset(x: 3, y: -3)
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
    }
}

// MARK: - 临期行

struct FoodItemRow: View {
    @Environment(KitchenStore.self) private var store
    let item: FoodItem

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
        .onTapGesture { store.showingItemEditor = item }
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
