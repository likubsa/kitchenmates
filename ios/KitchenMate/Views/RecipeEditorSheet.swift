import SwiftUI
import SwiftData

// MARK: - 菜谱编辑器

struct RecipeEditorSheet: View {
    @Environment(KitchenStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let recipe: Recipe?

    @State private var name = ""
    @State private var category: RecipeCategory = .dish
    @State private var minutes = 20
    @State private var difficulty = "简单"
    @State private var ingredients: [String] = []
    @State private var tools: [String] = []
    @State private var steps: [String] = []
    @State private var ingredientInput = ""
    @State private var stepInput = ""
    @State private var toolInput = ""
    @State private var toolSearch = ""

    private let foodLibrary = ["西红柿", "鸡蛋", "小葱", "大蒜", "生姜", "土豆", "青椒",
                              "西兰花", "黄瓜", "豆腐", "虾仁", "鸡胸肉", "五花肉", "牛肉",
                              "牛奶", "酸奶", "黄油", "面粉", "大米", "淀粉", "葱", "香菇"]

    /// 厨具候选来自「厨房」里的已有厨具（统一数据源，避免两套列表脱节）
    private var ownedCookware: [String] {
        store.kitchenItems.filter { $0.kind == .cookware && $0.isOwned }
            .map(\.name).sorted()
    }

    private var filteredCookware: [String] {
        let q = toolSearch.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return ownedCookware }
        return ownedCookware.filter { $0.contains(q) }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("基本信息") {
                    TextField("菜品名称", text: $name)
                    Picker("分类", selection: $category) {
                        ForEach(RecipeCategory.allCases) { c in
                            Text(c.displayName).tag(c)
                        }
                    }
                    .pickerStyle(.segmented)

                    HStack {
                        Text("耗时")
                        Spacer()
                        Stepper("\(minutes) 分钟", value: $minutes, in: 1...300, step: 5)
                            .labelsHidden()
                        Text("\(minutes) 分钟")
                            .foregroundStyle(Theme.muted)
                    }

                    Picker("难度", selection: $difficulty) {
                        ForEach(["简单", "中等", "较难"], id: \.self) { Text($0).tag($0) }
                    }
                }

                Section("所需食材") {
                    ForEach(ingredients, id: \.self) { item in
                        HStack {
                            Text(item)
                            Spacer()
                            Button {
                                ingredients.removeAll { $0 == item }
                            } label: {
                                Image(systemName: "minus.circle.fill")
                                    .foregroundStyle(Theme.muted)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    HStack {
                        TextField("输入食材名", text: $ingredientInput)
                            .onSubmit(addIngredient)
                        Button("添加", action: addIngredient)
                            .disabled(ingredientInput.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                    // 快选
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(foodLibrary, id: \.self) { food in
                                Button {
                                    if !ingredients.contains(food) { ingredients.append(food) }
                                } label: {
                                    Text(food)
                                        .font(.system(size: 12, weight: .medium))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                        .background(Capsule().fill(Color(hex: "EAE5DC")))
                                        .foregroundStyle(Theme.ink2)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                Section("所需厨具") {
                    ForEach(tools, id: \.self) { tool in
                        HStack {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(Theme.success)
                                .font(.system(size: 13))
                            Text(tool)
                            Spacer()
                            Button {
                                tools.removeAll { $0 == tool }
                            } label: {
                                Image(systemName: "minus.circle.fill")
                                    .foregroundStyle(Theme.muted)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    // 厨房已有厨具（可搜索），点选即加入菜谱
                    TextField("搜索厨房里的厨具", text: $toolSearch)
                    if filteredCookware.isEmpty {
                        Text(ownedCookware.isEmpty ? "厨房清单里还没有厨具，请先在「厨房」添加" : "没有匹配的厨具，可在下方自定义新增")
                            .font(.system(size: 11))
                            .foregroundStyle(Theme.muted)
                    } else {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                ForEach(filteredCookware, id: \.self) { tool in
                                    Button {
                                        if !tools.contains(tool) { tools.append(tool) }
                                    } label: {
                                        HStack(spacing: 3) {
                                            Image(systemName: tools.contains(tool) ? "checkmark.circle.fill" : "plus.circle")
                                            Text(tool)
                                        }
                                        .font(.system(size: 12, weight: .medium))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                        .background(Capsule().fill(Color(hex: "E7EDF3")))
                                        .foregroundStyle(Color(hex: "41627A"))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }

                    // 自定义新增：同时写入厨房清单，保证数据源统一
                    HStack {
                        TextField("自定义厨具名", text: $toolInput)
                            .onSubmit(addCustomTool)
                        Button("添加", action: addCustomTool)
                            .disabled(toolInput.trimmingCharacters(in: .whitespaces).isEmpty)
                    }

                    Text("自定义厨具会同步写入「厨房」清单；之后再建菜谱即可直接搜到。删除厨房厨具不影响已保存菜谱，只是推荐时会提示缺少。")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.muted)
                }

                Section("制作步骤") {
                    ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text("步骤 \(index + 1)")
                                    .font(.system(size: 12, weight: .semibold))
                                Spacer()
                                Button {
                                    steps.remove(at: index)
                                } label: {
                                    Image(systemName: "minus.circle.fill")
                                        .foregroundStyle(Theme.muted)
                                }
                                .buttonStyle(.plain)
                            }
                            Text(step)
                                .font(.system(size: 13))
                                .foregroundStyle(Theme.ink2)
                        }
                    }
                    HStack {
                        TextField("输入步骤", text: $stepInput, axis: .vertical)
                            .onSubmit(addStep)
                        Button("添加", action: addStep)
                            .disabled(stepInput.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                }
            }
            .navigationTitle(recipe == nil ? "新增我的菜谱" : "编辑菜谱")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("保存") { save() }
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear(perform: loadIfNeeded)
        }
    }

    private func loadIfNeeded() {
        guard let recipe else { return }
        name = recipe.name
        category = recipe.category
        minutes = recipe.cookingMinutes
        difficulty = recipe.difficulty
        ingredients = recipe.ingredients.map(\.name)
        tools = recipe.tools.map(\.name)
        steps = recipe.steps.sorted { $0.order < $1.order }.map(\.detail)
    }

    private func addIngredient() {
        let trimmed = ingredientInput.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty, !ingredients.contains(trimmed) else { return }
        ingredients.append(trimmed)
        ingredientInput = ""
    }

    private func addStep() {
        let trimmed = stepInput.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        steps.append(trimmed)
        stepInput = ""
    }

    /// 自定义厨具：写入厨房清单（统一数据源）+ 加入当前菜谱所需厨具。
    private func addCustomTool() {
        let trimmed = toolInput.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        if !tools.contains(trimmed) { tools.append(trimmed) }
        // 厨房里还没有就新建，避免重复
        if !store.kitchenItems.contains(where: { $0.kind == .cookware && $0.name == trimmed }) {
            store.addKitchenItem(name: trimmed, kind: .cookware)
        }
        toolInput = ""
        store.flash("已添加厨具「\(trimmed)」并同步到厨房")
    }

    private func save() {
        store.saveRecipe(name: name.trimmingCharacters(in: .whitespaces),
                         category: category,
                         minutes: minutes,
                         difficulty: difficulty,
                         ingredients: ingredients,
                         tools: tools,
                         steps: steps,
                         editing: recipe)
        dismiss()
    }
}

// MARK: - 建模入口

struct ModelingSheet: View {
    @Environment(KitchenStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                Button {
                    // 先进入拍摄指导，用户看完示意图后再开相机
                    dismiss()
                    store.showingCameraGuide = true
                } label: {
                    ModelingOption(
                        icon: "camera",
                        title: "拍照识别建模",
                        subtitle: "拍摄冰箱内部，自动识别空间分层",
                        tint: Theme.cold
                    )
                }
                .buttonStyle(.plain)

                Button {
                    // 呈现手动编辑器（支持新建分区与调整已有结构）
                    dismiss()
                    store.showingManualEditor = true
                } label: {
                    ModelingOption(
                        icon: "square.grid.2x2",
                        title: "手动创建 / 调整空间",
                        subtitle: "自定义冷冻/冷藏室、层数与门格",
                        tint: Theme.accent
                    )
                }
                .buttonStyle(.plain)

                HintBanner(icon: "sparkles",
                          text: "拍照识别先展示拍摄示意图，按提示拍全冷藏室、各层与门格，系统再识别分层；也可直接用手动方式精确建模。")

                Spacer()
            }
            .padding(20)
            .background(Theme.bg)
            .navigationTitle("建模冰箱空间")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { dismiss() }
                }
            }
        }
    }
}

struct ModelingOption: View {
    let icon: String
    let title: String
    let subtitle: String
    let tint: Color

    var body: some View {
        HStack(spacing: 13) {
            Image(systemName: icon)
                .font(.system(size: 22))
                .foregroundStyle(tint)
                .frame(width: 44, height: 44)
                .background(
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .fill(tint.opacity(0.12))
                )
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                Text(subtitle)
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.muted)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Theme.muted)
        }
        .padding(14)
        .card()
    }
}

// MARK: - 手动建模编辑器

struct ManualModelEditor: View {
    @Environment(KitchenStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var newCompName = ""
    @State private var newCompType: CompartmentType = .fridge
    @State private var editingShelf: Shelf?
    @State private var shelfDraftName = ""

    /// 当前选中的样式：暂存优先，否则取已保存样式
    private var activeStyle: FridgeStyle { store.pendingStyle ?? store.fridgeStyle }

    var body: some View {
        NavigationStack {
            List {
                // 冰箱样式：点选只暂存，保存时才生效
                Section {
                    stylePicker
                    styleDiagram
                } header: {
                    Text("冰箱样式（开门方式）")
                } footer: {
                    Text(store.pendingStyle != nil && store.pendingStyle != store.fridgeStyle
                         ? "已选择「\(activeStyle.displayName)」，尚未保存；点右上角保存后才生效，有食材时会先确认。"
                         : "点样式查看全打开结构示意；仅点选不会改动冰箱结构。")
                }

                if store.compartments.isEmpty {
                    Section {
                        VStack(spacing: 10) {
                            Image(systemName: "refrigerator").font(.system(size: 36)).foregroundStyle(Theme.muted)
                            Text("冰箱里还没有分区").font(.headline)
                            Text("把不想要的分区都删掉后会来到这里，可以随时重新添加。")
                                .font(.system(size: 12)).foregroundStyle(Theme.muted)
                                .multilineTextAlignment(.center)
                            Button {
                                store.addNewFridge()
                            } label: {
                                Label("添加一个新的冰箱吧", systemImage: "plus.circle.fill")
                            }
                            .buttonStyle(.borderedProminent).tint(Theme.accent)
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 12)
                    }
                }

                Section {
                    ForEach(store.compartments.sorted { $0.sortOrder < $1.sortOrder }) { compartment in
                        compartmentBlock(compartment)
                    }
                } header: {
                    Text("分区与分层")
                } footer: {
                    Text("删除层板会让该格消失，格内食材也会一并移除；删除前请确认。门格与柜内层都可单独增删。")
                }

                // 新增分区：类型用下拉选择，避免分段控件文字被截断看不清
                Section("新增分区") {
                    TextField("分区名称（留空按类型自动命名）", text: $newCompName)
                    Picker("分区类型", selection: $newCompType) {
                        ForEach(CompartmentType.allCases, id: \.self) { t in
                            Text(t.displayName).tag(t)
                        }
                    }
                    .pickerStyle(.menu)
                    Button {
                        let name = newCompName.trimmingCharacters(in: .whitespaces).isEmpty
                            ? newCompType.displayName
                            : newCompName.trimmingCharacters(in: .whitespaces)
                        store.addCompartment(name: name, type: newCompType)
                        newCompName = ""
                        store.flash("已添加分区：\(name)")
                    } label: {
                        Label("添加分区", systemImage: "plus.circle.fill")
                    }
                }
            }
            .navigationTitle("建模 / 调整空间")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") {
                        store.pendingStyle = nil
                        dismiss()
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("保存") {
                        let needsConfirm = store.commitPendingStyle()
                        if !needsConfirm { dismiss() }
                    }
                    .fontWeight(.semibold)
                }
            }
            .sheet(item: $editingShelf) { shelf in
                shelfRenameSheet(shelf)
            }
            .alert("切换冰箱样式？", isPresented: Binding(
                get: { store.pendingStyleSwitch != nil },
                set: { if !$0 { store.pendingStyleSwitch = nil } }
            )) {
                Button("返回建模", role: .cancel) { store.pendingStyleSwitch = nil }
                Button("确认清空并保存", role: .destructive) {
                    if let style = store.pendingStyleSwitch { store.apply(style: style) }
                    dismiss()
                }
            } message: {
                Text("将按「\(store.pendingStyleSwitch?.displayName ?? "")」重建分区，当前 \(store.foodItems.count) 件食材会被清空（分区结构不同，无法安全映射）。确认继续吗？")
            }
        }
    }

    /// 样式选择网格：七种门型 + 自定义
    private var stylePicker: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 8) {
            ForEach(FridgeStyle.allCases) { style in
                Button {
                    store.stage(style: style)
                } label: {
                    VStack(spacing: 3) {
                        FridgeStyleIcon(style: style)
                            .frame(height: 28)
                        Text(style.displayName)
                            .font(.system(size: 10.5, weight: .semibold))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 9)
                            .fill(activeStyle == style ? Color(hex: "FDF0E9") : Theme.surface)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 9)
                            .strokeBorder(activeStyle == style ? Theme.accent : Theme.line, lineWidth: activeStyle == style ? 2 : 1)
                    )
                }
                .buttonStyle(.plain)
                .foregroundStyle(activeStyle == style ? Theme.accent : Theme.ink)
            }
        }
    }

    /// 全打开结构示意图：每个间室一行，左柜内层右门格
    @ViewBuilder
    private var styleDiagram: some View {
        let plan = FridgeStylePlan.plan(for: activeStyle) ?? []
        if plan.isEmpty {
            Text("自定义：沿用当前分区，可继续增删")
                .font(.system(size: 10.5)).foregroundStyle(Theme.muted)
                .frame(maxWidth: .infinity).padding(.vertical, 8)
        } else {
            VStack(alignment: .leading, spacing: 8) {
                ForEach(plan, id: \.name) { cp in
                    VStack(alignment: .leading, spacing: 5) {
                        HStack {
                            Text(cp.name).font(.system(size: 11, weight: .bold))
                            Text(cp.temperature).font(.system(size: 9.5)).foregroundStyle(Color(hex: "8A7A62"))
                            Spacer()
                            Text(cp.type.displayName).font(.system(size: 9, weight: .semibold)).foregroundStyle(Theme.cold)
                        }
                        HStack(alignment: .top, spacing: 8) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("柜内层 · \(cp.shelves.count)").font(.system(size: 9, weight: .bold)).foregroundStyle(Theme.ink2)
                                ForEach(cp.shelves, id: \.name) { sh in
                                    Text("· \(sh.name)").font(.system(size: 9)).foregroundStyle(Theme.muted)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            VStack(alignment: .leading, spacing: 3) {
                                Text("门格 · \(cp.doors.flatMap(\.shelves).count)").font(.system(size: 9, weight: .bold)).foregroundStyle(Theme.ink2)
                                ForEach(cp.doors.flatMap(\.shelves), id: \.name) { bin in
                                    Text("· \(bin.name)").font(.system(size: 9)).foregroundStyle(Theme.muted)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    .padding(8)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Color.white))
                    .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(cp.type.isFrozen ? Color(hex: "B4CBDA") : Color(hex: "C3D3DE"), lineWidth: 1))
                }
            }
        }
    }

    @ViewBuilder
    private func compartmentBlock(_ compartment: FridgeCompartment) -> some View {
        // 门格虽然在 SwiftData 里同挂在 compartment.shelves 上，但必须只出现在下方「门储物格」区，
        // 不能混进柜内层列表（否则冷藏室柜内层里会冒出「上门格 / 中门格」）。
        let cabinetShelves = compartment.shelves
            .filter { $0.door == nil }
            .sorted { $0.sortOrder < $1.sortOrder }
        let orderedComps = store.compartments.sorted { $0.sortOrder < $1.sortOrder }
        let compIndex = orderedComps.firstIndex { $0.uuid == compartment.uuid } ?? 0

        VStack(alignment: .leading, spacing: 8) {
            // 分区标题：点击改名、上下移动分区、温度单独入口
            HStack {
                TextField("分区名称", text: Binding(
                    get: { compartment.name },
                    set: { store.rename(compartment: compartment,
                                        name: $0, type: compartment.type) }
                ))
                .font(.system(size: 14, weight: .semibold))
                .textFieldStyle(.plain)
                Spacer()
                HStack(spacing: 2) {
                    Button {
                        store.move(compartment: compartment, direction: -1)
                        store.flash("已上移分区")
                    } label: {
                        Image(systemName: "chevron.up")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(Theme.ink2)
                            .frame(width: 22, height: 22)
                    }
                    .buttonStyle(.plain)
                    .disabled(compIndex == 0)
                    .accessibilityLabel("上移\(compartment.name)")

                    Button {
                        store.move(compartment: compartment, direction: 1)
                        store.flash("已下移分区")
                    } label: {
                        Image(systemName: "chevron.down")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(Theme.ink2)
                            .frame(width: 22, height: 22)
                    }
                    .buttonStyle(.plain)
                    .disabled(compIndex == orderedComps.count - 1)
                    .accessibilityLabel("下移\(compartment.name)")
                }
                Button {
                    store.editingTemperatureFor = compartment
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "thermometer")
                        Text(compartment.temperatureRange)
                    }
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Theme.cold)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("修改\(compartment.name)温度")
            }

            // 温区类型：下拉选择，而不是看起来像页面切换的分段导航
            Picker("温区类型", selection: Binding(
                get: { compartment.type },
                set: { store.rename(compartment: compartment, name: compartment.name, type: $0) }
            )) {
                ForEach(CompartmentType.allCases, id: \.self) { t in
                    Text(t.displayName).tag(t)
                }
            }
            .pickerStyle(.menu)

            // 柜内层（不含门格）
            ForEach(cabinetShelves) { shelf in
                shelfRow(shelf)
            }
            Button {
                let name = "第\(cabinetShelves.count + 1)层"
                store.addShelf(to: compartment, name: name)
                store.flash("已添加：\(name)")
            } label: {
                Label("增加层板", systemImage: "plus")
                    .font(.system(size: 12))
            }

            // 门储物格
            VStack(alignment: .leading, spacing: 7) {
                Divider().padding(.top, 4)
                HStack {
                    Label("门储物格", systemImage: "door.left.hand.open")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Theme.ink2)
                    Spacer()
                    Button {
                        let name = compartment.type == .freezer ? "冷冻门" : "冷藏门"
                        store.addDoor(to: compartment, name: name)
                        store.flash("已添加：\(name)")
                    } label: {
                        Label("增加门", systemImage: "plus")
                            .font(.system(size: 11))
                    }
                    .buttonStyle(.plain)
                }

                ForEach(compartment.doors.sorted { $0.sortOrder < $1.sortOrder }) { door in
                    VStack(alignment: .leading, spacing: 5) {
                        HStack {
                            TextField("门名称", text: Binding(
                                get: { door.name },
                                set: { store.rename(door: door, name: $0) }
                            ))
                            .font(.system(size: 12, weight: .semibold))
                            .textFieldStyle(.plain)
                            Button(role: .destructive) {
                                store.delete(door: door)
                            } label: {
                                Image(systemName: "trash")
                                    .font(.system(size: 11))
                            }
                            .buttonStyle(.plain)
                        }
                        // 门左右/门轴方向（以人面对冰箱为基准），与 Demo 一致可手动调整。
                        // 拆成两行自定义下拉：避免两个 .menu Picker 并排时窄屏标签上浮错位。
                        doorSettingRow(title: "门位置", value: door.side.displayName) {
                            ForEach(DoorSide.allCases, id: \.self) { s in
                                Button {
                                    store.setDoor(door: door, side: s)
                                    store.flash("已设为\(s.displayName)")
                                } label: {
                                    HStack {
                                        Text(s.displayName)
                                        if s == door.side {
                                            Spacer()
                                            Image(systemName: "checkmark")
                                        }
                                    }
                                }
                            }
                        }
                        doorSettingRow(title: "门轴方向", value: door.hinge.displayName) {
                            ForEach(HingeDirection.allCases, id: \.self) { h in
                                Button {
                                    store.setDoor(door: door, hinge: h)
                                    store.flash("已设为\(h.displayName)")
                                } label: {
                                    HStack {
                                        Text(h.displayName)
                                        if h == door.hinge {
                                            Spacer()
                                            Image(systemName: "checkmark")
                                        }
                                    }
                                }
                            }
                        }
                        ForEach(door.shelves.sorted { $0.sortOrder < $1.sortOrder }) { doorShelf in
                            shelfRow(doorShelf, isDoorShelf: true)
                        }
                        Button {
                            let next = FridgeStylePlan.nextDoorShelfName(existing: door.shelves.map(\.name))
                            store.addDoorShelf(to: door, name: next.name, insertAt: next.insertAt)
                            store.flash("已增加：\(next.name)（名称可改）")
                        } label: {
                            Label("增加门格", systemImage: "plus")
                                .font(.system(size: 11))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(9)
                    .background(
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .fill(Color(hex: "FBF9F6"))
                    )
                }
            }
        }
        .padding(.vertical, 4)
    }

    /// 门设置单行：左侧固定宽度标签 + 右侧胶囊下拉，窄屏不错位、选项文字不截断
    private func doorSettingRow<Content: View>(
        title: String,
        value: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Theme.ink2)
                .frame(width: 52, alignment: .leading)
            Menu {
                content()
            } label: {
                HStack(spacing: 4) {
                    Text(value)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Theme.accent)
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(Theme.accent)
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Theme.surface)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(Theme.line, lineWidth: 1)
                )
                .contentShape(Rectangle())
            }
            .menuStyle(.borderlessButton)
            .frame(maxWidth: .infinity)
        }
    }

    @ViewBuilder
    private func shelfRow(_ shelf: Shelf, isDoorShelf: Bool = false) -> some View {
        HStack {
            Button {
                shelfDraftName = shelf.name
                editingShelf = shelf
            } label: {
                HStack {
                    Image(systemName: "square.on.square")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.muted)
                    Text(shelf.name)
                        .font(.system(size: 12))
                    if !shelf.note.isEmpty {
                        Text("· \(shelf.note)")
                            .font(.system(size: 10))
                            .foregroundStyle(Theme.muted)
                    }
                }
            }
            .buttonStyle(.plain)
            Spacer()
            Button(role: .destructive) {
                if isDoorShelf {
                    store.delete(doorShelf: shelf)
                } else {
                    store.delete(shelf: shelf)
                }
                store.flash("已移除：\(shelf.name)")
            } label: {
                Image(systemName: "trash")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.danger)
            }
            .buttonStyle(.plain)
        }
    }

    private func shelfRenameSheet(_ shelf: Shelf) -> some View {
        NavigationStack {
            Form {
                Section("层板名称") {
                    TextField("名称", text: $shelfDraftName)
                }
                Section("用途备注（可选）") {
                    TextField("如：熟食/开封、奶制品", text: Binding(
                        get: { shelf.note },
                        set: { shelf.note = $0 }
                    ))
                }
            }
            .navigationTitle("调整层板")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("取消") { editingShelf = nil } }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("保存") {
                        let name = shelfDraftName.trimmingCharacters(in: .whitespaces)
                        store.rename(shelf: shelf, name: name.isEmpty ? shelf.name : name, note: shelf.note)
                        editingShelf = nil
                        store.flash("层板已更新")
                    }
                }
            }
        }
    }
}

// MARK: - 温度设置

struct TemperatureEditSheet: View {
    @Environment(KitchenStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let compartment: FridgeCompartment
    @State private var draft: String = ""

    private let presets: [String] = ["2~6°C", "0~4°C", "-18°C", "-20°C"]

    var body: some View {
        NavigationStack {
            Form {
                Section("当前温区") {
                    Text("\(compartment.name) · \(compartment.type.displayName)")
                        .foregroundStyle(Theme.muted)
                }
                Section("温度区间") {
                    TextField("如 2~6°C", text: $draft)
                }
                Section("常用设置") {
                    ForEach(presets, id: \.self) { p in
                        Button {
                            draft = p
                        } label: {
                            HStack {
                                Text(p)
                                Spacer()
                                if draft == p {
                                    Image(systemName: "checkmark")
                                        .foregroundStyle(Theme.accent)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .navigationTitle("温度设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("保存") {
                        store.updateTemperature(compartment: compartment, range: draft)
                        dismiss()
                        store.flash("温度已更新")
                    }
                }
            }
            .onAppear { draft = compartment.temperatureRange }
        }
    }
}
