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

    var body: some View {
        NavigationStack {
            List {
                if store.compartments.isEmpty {
                    Section {
                        HintBanner(icon: "refrigerator",
                                   text: "还没有任何分区。先用下方按钮添加「冷藏室」与「冷冻室」，再逐层添加隔板与门格。")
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

                // 新增分区
                Section("新增分区") {
                    HStack {
                        TextField("分区名称", text: $newCompName)
                        Picker("类型", selection: $newCompType) {
                            ForEach(CompartmentType.allCases, id: \.self) { t in
                                Text(t.displayName).tag(t)
                            }
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 130)
                    }
                    Button {
                        let name = newCompName.trimmingCharacters(in: .whitespaces).isEmpty
                            ? (newCompType == .freezer ? "冷冻室" : "冷藏室")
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
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
            .sheet(item: $editingShelf) { shelf in
                shelfRenameSheet(shelf)
            }
        }
    }

    @ViewBuilder
    private func compartmentBlock(_ compartment: FridgeCompartment) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            // 分区标题：点击改名，温度单独入口
            HStack {
                TextField("分区名称", text: Binding(
                    get: { compartment.name },
                    set: { store.rename(compartment: compartment,
                                        name: $0, type: compartment.type) }
                ))
                .font(.system(size: 14, weight: .semibold))
                .textFieldStyle(.plain)
                Spacer()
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

            Picker("温区", selection: Binding(
                get: { compartment.type },
                set: { store.rename(compartment: compartment, name: compartment.name, type: $0) }
            )) {
                ForEach(CompartmentType.allCases, id: \.self) { t in
                    Text(t.displayName).tag(t)
                }
            }
            .pickerStyle(.segmented)

            // 柜内层
            ForEach(compartment.shelves.sorted { $0.sortOrder < $1.sortOrder }) { shelf in
                shelfRow(shelf)
            }
            Button {
                let name = "第\(compartment.shelves.count + 1)层"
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
                        ForEach(door.shelves.sorted { $0.sortOrder < $1.sortOrder }) { doorShelf in
                            shelfRow(doorShelf, isDoorShelf: true)
                        }
                        Button {
                            store.addDoorShelf(to: door, name: "第\(door.shelves.count + 1)格")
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
