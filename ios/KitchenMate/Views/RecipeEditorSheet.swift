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

    private let foodLibrary = ["西红柿", "鸡蛋", "小葱", "大蒜", "生姜", "土豆", "青椒",
                              "西兰花", "黄瓜", "豆腐", "虾仁", "鸡胸肉", "五花肉", "牛肉",
                              "牛奶", "酸奶", "黄油", "面粉", "大米", "淀粉", "葱", "香菇"]
    private let toolLibrary = ["炒锅", "汤锅", "蒸锅", "烤箱", "平底锅", "微波炉",
                              "搅拌机", "打蛋器", "保鲜盒", "电饭煲", "砂锅"]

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
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(toolLibrary, id: \.self) { tool in
                                Button {
                                    if !tools.contains(tool) { tools.append(tool) }
                                } label: {
                                    Text(tool)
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
    @State private var showingCamera = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                Button {
                    showingCamera = true
                    dismiss()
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
                    dismiss()
                } label: {
                    ModelingOption(
                        icon: "square.grid.2x2",
                        title: "手动创建空间",
                        subtitle: "自定义冷冻/冷藏室与层数",
                        tint: Theme.accent
                    )
                }
                .buttonStyle(.plain)

                HintBanner(icon: "sparkles",
                          text: "拍照识别使用 VisionKit 实时物体检测 + 自定义空间分割模型；真机可识别隔板数量与冷冻/冷藏分区。")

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
    @State private var fridgeName = ""
    @State private var newCompName = ""

    var body: some View {
        NavigationStack {
            List {
                Section("冰箱名称") {
                    TextField("冰箱名称", text: $fridgeName)
                }

                Section {
                    ForEach(store.compartments) { compartment in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text(compartment.name)
                                    .font(.system(size: 14, weight: .semibold))
                                Spacer()
                                Text(compartment.type.displayName)
                                    .font(.system(size: 11))
                                    .foregroundStyle(Theme.muted)
                            }
                            ForEach(compartment.shelves.sorted { $0.sortOrder < $1.sortOrder }) { shelf in
                                HStack {
                                    Text(shelf.name)
                                        .font(.system(size: 13))
                                    if !shelf.note.isEmpty {
                                        Text("· \(shelf.note)")
                                            .font(.system(size: 11))
                                            .foregroundStyle(Theme.muted)
                                    }
                                    Spacer()
                                    Button {
                                        store.delete(shelf: shelf)
                                    } label: {
                                        Image(systemName: "trash")
                                            .font(.system(size: 12))
                                            .foregroundStyle(Theme.danger)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            Button {
                                store.addShelf(to: compartment, name: "第\(compartment.shelves.count + 1)层")
                            } label: {
                                Label("增加一层", systemImage: "plus")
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
                                            Button {
                                                store.delete(door: door)
                                            } label: {
                                                Image(systemName: "trash")
                                                    .font(.system(size: 11))
                                                    .foregroundStyle(Theme.danger)
                                            }
                                            .buttonStyle(.plain)
                                        }

                                        ForEach(door.shelves.sorted { $0.sortOrder < $1.sortOrder }) { doorShelf in
                                            HStack {
                                                Text(doorShelf.name)
                                                    .font(.system(size: 11.5))
                                                    .foregroundStyle(Theme.ink2)
                                                Spacer()
                                                Button {
                                                    store.delete(doorShelf: doorShelf)
                                                } label: {
                                                    Image(systemName: "xmark.circle")
                                                        .font(.system(size: 11))
                                                        .foregroundStyle(Theme.muted)
                                                }
                                                .buttonStyle(.plain)
                                            }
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
                    .onDelete { offsets in
                        // SwiftData 关系删除走 store
                    }
                } header: {
                    Text("分区与分层")
                } footer: {
                    Text("删除分层时，该层内食材会一并移除。冷藏室门上通常还有 2-3 个储物格（放饮料、酱料、鸡蛋），可单独建门与门格。")
                }
            }
            .navigationTitle("手动创建空间")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
            .onAppear {
                fridgeName = store.compartments.first?.name ?? "主冰箱"
            }
        }
    }
}
