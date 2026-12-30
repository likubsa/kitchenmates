import SwiftUI
import SwiftData

// MARK: - 食材编辑弹窗

/// 编辑已有食材：数量、单位、保质期、存放层。
struct FoodItemEditorSheet: View {
    @Environment(KitchenStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let item: FoodItem

    @State private var quantity: Double = 1
    @State private var unit: String = "份"
    @State private var remainingDays: Int = 7
    @State private var selectedShelfID: UUID?
    @State private var showingDeleteConfirm = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 12) {
                        FoodBadge(text: item.name,
                                  color: Color(hex: item.category.hexColor),
                                  size: 44)
                            .font(.system(size: 19, weight: .bold))
                        VStack(alignment: .leading, spacing: 3) {
                            Text(item.name)
                                .font(.system(size: 15, weight: .semibold))
                            Text("\(item.category.displayName) · \(currentShelfName)")
                                .font(.system(size: 11.5))
                                .foregroundStyle(Theme.muted)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section("数量") {
                    HStack {
                        TextField("数量", value: $quantity, format: .number)
                            .keyboardType(.decimalPad)
                        TextField("单位", text: $unit)
                            .frame(width: 80)
                    }
                }

                Section("保鲜期") {
                    Stepper(value: $remainingDays, in: -30...365) {
                        HStack {
                            Text("剩余天数")
                            Spacer()
                            Text(remainingDays < 0 ? "已过期 \(abs(remainingDays)) 天" : "\(remainingDays) 天")
                                .foregroundStyle(remainingDays < 0 ? Theme.danger
                                                : remainingDays <= 2 ? Theme.warning : Theme.ink)
                        }
                    }
                }

                Section("存放位置") {
                    ForEach(allShelves, id: \.uuid) { shelf in
                        Button {
                            selectedShelfID = shelf.uuid
                        } label: {
                            HStack {
                                FoodBadge(text: shelf.name,
                                          color: selectedShelfID == shelf.uuid ? Theme.accent : Color(hex: "B9C6CF"),
                                          size: 24)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("\(shelf.compartment?.name ?? "") · \(shelf.name)")
                                        .foregroundStyle(Theme.ink)
                                    if !shelf.note.isEmpty {
                                        Text(shelf.note)
                                            .font(.system(size: 11))
                                            .foregroundStyle(Theme.muted)
                                    }
                                }
                                Spacer()
                                if selectedShelfID == shelf.uuid {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 13, weight: .bold))
                                        .foregroundStyle(Theme.accent)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                        .contentShape(Rectangle())
                    }
                }

                Section {
                    Button(role: .destructive) {
                        showingDeleteConfirm = true
                    } label: {
                        Label("删除该食材", systemImage: "trash")
                    }
                }
            }
            .navigationTitle(item.name)
            .navigationBarTitleDisplayMode(.inline)
            .alert("删除「\(item.name)」？", isPresented: $showingDeleteConfirm) {
                Button("取消", role: .cancel) {}
                Button("删除", role: .destructive) {
                    store.delete(item: item)
                    dismiss()
                    store.flash("已删除「\(item.name)」")
                }
            } message: {
                Text("删除后不可恢复，该食材将不再参与推荐。")
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("保存") {
                        store.update(item: item,
                                     quantity: quantity,
                                     unit: unit,
                                     remainingDays: remainingDays)
                        if let target = allShelves.first(where: { $0.uuid == selectedShelfID }),
                           item.shelf?.uuid != target.uuid {
                            store.move(item: item, to: target)
                        }
                        store.flash("已更新「\(item.name)」")
                        dismiss()
                    }
                }
            }
            .onAppear {
                quantity = item.quantity
                unit = item.unit
                remainingDays = item.remainingDays
                selectedShelfID = item.shelf?.uuid
            }
        }
    }

    private var allShelves: [Shelf] {
        store.compartments
            .sorted { $0.sortOrder < $1.sortOrder }
            .flatMap { $0.shelves.sorted { $0.sortOrder < $1.sortOrder } }
    }

    private var currentShelfName: String {
        guard let shelf = item.shelf else { return "未指定位置" }
        return "\(shelf.compartment?.name ?? "") · \(shelf.name)"
    }
}

// MARK: - 添加食材弹窗

/// 向指定层添加食材：支持常用食材快选与自定义新增。
struct AddFoodItemSheet: View {
    @Environment(KitchenStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let shelf: Shelf
    @State private var name = ""
    @State private var quantity: Double = 1
    @State private var category: FoodCategory = .vegetable
    @State private var days = 7
    @State private var searchText = ""

    private let library: [(String, FoodCategory)] = [
        ("西兰花", .vegetable), ("青椒", .vegetable), ("土豆", .vegetable), ("洋葱", .vegetable),
        ("茄子", .vegetable), ("冬瓜", .vegetable), ("莲藕", .vegetable), ("金针菇", .vegetable),
        ("香菇", .vegetable), ("海带", .vegetable), ("紫菜", .other), ("排骨", .meat),
        ("牛腩", .meat), ("牛肉", .meat), ("猪肉", .meat), ("虾皮", .seafood),
        ("带鱼", .seafood), ("酸奶", .dairy), ("淡奶油", .dairy), ("香蕉", .fruit),
        ("橙子", .fruit), ("草莓", .fruit), ("牛油果", .fruit), ("芒果", .fruit),
        ("西柚", .fruit), ("柠檬", .fruit), ("西米", .grain), ("淀粉", .grain),
        ("味噌", .other), ("蜂蜜", .other), ("花生米", .other), ("干辣椒", .spice)
    ]

    var body: some View {
        NavigationStack {
            List {
                Section {
                    TextField("食材名称", text: $name)
                    HStack {
                        Text("数量")
                        Stepper(value: $quantity, in: 1...999) {
                            Text("\(Int(quantity))")
                        }
                        .labelsHidden()
                    }
                    Picker("分类", selection: $category) {
                        ForEach(FoodCategory.allCases) { c in
                            Text(c.displayName).tag(c)
                        }
                    }
                    Stepper(value: $days, in: 0...365) {
                        HStack {
                            Text("保质期")
                            Spacer()
                            Text(days == 0 ? "今天到期" : "\(days) 天")
                                .foregroundStyle(days <= 2 ? Theme.warning : Theme.ink)
                        }
                    }
                } header: {
                    Text("自定义新增")
                } footer: {
                    Text("将添加到：\(shelf.compartment?.name ?? "") · \(shelf.name)。临期（≤2 天）会标橙提醒。")
                }

                Section("常用食材") {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 88), spacing: 8)], spacing: 8) {
                        ForEach(filteredLibrary.indices, id: \.self) { index in
                            let item = filteredLibrary[index]
                            Button {
                                add(item.0, item.1)
                            } label: {
                                VStack(spacing: 5) {
                                    ZStack(alignment: .topTrailing) {
                                        FoodBadge(text: item.0,
                                                  color: Color(hex: item.1.hexColor),
                                                  size: 26)
                                        if let existing = store.existingItem(name: item.0, in: shelf) {
                                            Text("已有 \(Int(existing.quantity))")
                                                .font(.system(size: 8, weight: .bold))
                                                .foregroundStyle(.white)
                                                .padding(.horizontal, 4)
                                                .padding(.vertical, 1)
                                                .background(Capsule().fill(Theme.accent))
                                                .offset(x: 8, y: -6)
                                        }
                                    }
                                    Text(item.0)
                                        .font(.system(size: 11))
                                        .foregroundStyle(Theme.ink2)
                                        .lineLimit(1)
                                    if store.existingItem(name: item.0, in: shelf) != nil {
                                        Text("已有 · 再加")
                                            .font(.system(size: 9, weight: .semibold))
                                            .foregroundStyle(Theme.accent)
                                    }
                                }
                                .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle("添加食材")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, prompt: "搜索食材")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("添加") {
                        add(name, category)
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    private var filteredLibrary: [(String, FoodCategory)] {
        guard !searchText.isEmpty else { return library }
        return library.filter { $0.0.contains(searchText) }
    }

    private func add(_ itemName: String, _ itemCategory: FoodCategory) {
        let trimmed = itemName.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        store.addItem(name: trimmed,
                      category: itemCategory,
                      quantity: quantity,
                      unit: "份",
                      remainingDays: days,
                      to: shelf)
        store.flash("已添加「\(trimmed)」到\(shelf.name)")
        dismiss()
    }
}
