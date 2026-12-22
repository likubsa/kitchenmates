import SwiftUI
import SwiftData

// MARK: - 发现页（推荐）

struct DiscoverView: View {
    @Environment(KitchenStore.self) private var store
    @State private var selectedRecipe: Recipe?
    @State private var showingEditor = false
    @State private var editingRecipe: Recipe?

    private var filters: [RecipeFilter] {
        [.all, .category(.dish), .category(.soup), .category(.dessert), .readyOnly, .almostReady]
    }

    var body: some View {
        @Bindable var store = store

        ScrollView {
            VStack(spacing: 12) {
                localLibraryBanner

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(filters) { filter in
                            FilterChip(title: filter.title,
                                       count: store.count(for: filter),
                                       isSelected: store.recipeFilter == filter) {
                                store.recipeFilter = filter
                            }
                        }
                    }
                    .padding(.horizontal, 18)
                }
                .scrollClipDisabled()

                LazyVStack(spacing: 10) {
                    if store.isSearching && !store.matches.isEmpty {
                        searchResultHeader
                    }
                    if store.matches.isEmpty {
                        emptyState
                    } else {
                        ForEach(store.matches, id: \.recipe.uuid) { match in
                            RecipeMatchCard(match: match) {
                                selectedRecipe = match.recipe
                            }
                        }
                    }
                }
                .padding(.horizontal, 18)
            }
            .padding(.bottom, 24)
        }
        .background(Theme.bg)
        .navigationTitle("发现")
        .searchable(text: $store.searchText,
                    placement: .navigationBarDrawer(displayMode: .always),
                    prompt: "搜菜名·食材·做法（如：西兰花 汤）")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    editingRecipe = nil
                    showingEditor = true
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(item: $selectedRecipe) { recipe in
            RecipeDetailSheet(recipe: recipe)
        }
        .sheet(isPresented: $showingEditor) {
            RecipeEditorSheet(recipe: editingRecipe)
        }
    }

    private var localLibraryBanner: some View {
        HintBanner(icon: "book.closed",
                   text: "内置 \(store.recipes.count) 道菜谱 · 本地规则推荐，完全离线可用",
                   tint: Color(hex: "40704A"),
                   background: Color(hex: "E6F1E6"))
        .padding(.horizontal, 18)
        .padding(.top, 4)
    }

    private var searchResultHeader: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Theme.accent)
            Text("“\(store.searchText)” 找到 \(store.matches.count) 道菜谱")
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(Theme.ink2)
            Spacer()
            Button("清除") { store.searchText = "" }
                .font(.system(size: 12))
                .foregroundStyle(Theme.accent)
        }
        .padding(.horizontal, 2)
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: store.isSearching ? "magnifyingglass" : "frying.pan")
                .font(.system(size: 36, weight: .light))
                .foregroundStyle(Theme.muted)
            Text(store.isSearching ? "没有找到相关菜谱" : "这个筛选下暂时没有菜谱")
                .font(.system(size: 15, weight: .semibold))
            Text(store.isSearching
                 ? "试试更短的关键词，多个词用空格隔开（如“西兰花 汤”）"
                 : "换个分类看看，或新增自己的菜谱")
                .font(.system(size: 12.5))
                .foregroundStyle(Theme.muted)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 44)
    }
}

// MARK: - 筛选标签

struct FilterChip: View {
    let title: String
    let count: Int
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 3) {
                Text(title)
                Text("\(count)")
                    .font(.system(size: 11, weight: .medium))
                    .opacity(0.55)
            }
            .font(.system(size: 12.5, weight: .semibold))
            .foregroundStyle(isSelected ? .white : Theme.ink2)
            .padding(.horizontal, 13)
            .padding(.vertical, 6)
            .background(
                Capsule().fill(isSelected ? Theme.ink : Theme.surface)
            )
            .overlay(
                Capsule().strokeBorder(isSelected ? .clear : Theme.line, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 推荐卡片

struct RecipeMatchCard: View {
    let match: RecipeMatch
    let action: () -> Void

    private var recipe: Recipe { match.recipe }

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack(spacing: 11) {
                FoodBadge(text: recipe.name,
                          color: Color(hex: recipe.category.hexColor),
                          size: 42)
                    .font(.system(size: 19, weight: .bold))

                VStack(alignment: .leading, spacing: 3) {
                    Text(recipe.name)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Theme.ink)
                    HStack(spacing: 8) {
                        Label("\(recipe.cookingMinutes)分钟", systemImage: "clock")
                        Label(recipe.difficulty, systemImage: "frying.pan")
                        Text(recipe.category.displayName)
                    }
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.muted)
                }

                Spacer()
                MatchBadge(percentage: match.percentage, isReady: match.isReady)
            }

            MatchBar(percentage: match.percentage, isReady: match.isReady)

            if match.missingIngredients.isEmpty && match.missingTools.isEmpty {
                Label("食材与厨具齐全，现在就能做", systemImage: "checkmark.circle.fill")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Color(hex: "4A7A4A"))
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 5) {
                        Text("还缺")
                            .font(.system(size: 11))
                            .foregroundStyle(Theme.muted)
                        ForEach(match.missingIngredients, id: \.self) { name in
                            Text(name)
                                .font(.system(size: 10.5, weight: .semibold))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Capsule().fill(Color(hex: "FBE8E5")))
                                .foregroundStyle(Color(hex: "A6493D"))
                        }
                        ForEach(match.missingTools, id: \.self) { name in
                            Text("\(name)（厨具）")
                                .font(.system(size: 10.5, weight: .semibold))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Capsule().fill(Color(hex: "E7EDF3")))
                                .foregroundStyle(Color(hex: "41627A"))
                        }
                    }
                    // 替代建议
                    ForEach(match.missingIngredients.filter { match.substitutions[$0] != nil }, id: \.self) { name in
                        if let sub = match.substitutions[name] {
                            Text("可用\(sub)替代")
                                .font(.system(size: 10.5, weight: .semibold))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Capsule().fill(Color(hex: "FCF0DF")))
                                .foregroundStyle(Color(hex: "9A6A22"))
                        }
                    }
                }
            }
        }
        .card()
        .contentShape(Rectangle())
        .onTapGesture(perform: action)
    }
}

// MARK: - 菜谱详情

struct RecipeDetailSheet: View {
    @Environment(KitchenStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let recipe: Recipe
    @State private var showingDeleteConfirm = false

    private var match: RecipeMatch {
        let snapshot = RecommendationEngine.snapshot(foodItems: store.foodItems,
                                                    kitchenItems: store.kitchenItems)
        return store.engine.evaluate(recipe, snapshot: snapshot)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    hero

                    if match.isReady {
                        HintBanner(icon: "checkmark.circle.fill",
                                  text: "食材与厨具齐全，现在就可以开做",
                                  tint: Color(hex: "40704A"),
                                  background: Color(hex: "E6F1E6"))
                    } else {
                        HintBanner(icon: "exclamationmark.triangle.fill",
                                  text: "还缺 \(match.lackCount) 样：\((match.missingIngredients + match.missingTools).joined(separator: "、"))",
                                  tint: Color(hex: "8E6220"),
                                  background: Color(hex: "FCF0DF"))
                    }

                    ingredientsSection
                    toolsSection
                    detailSections
                    stepsSection
                    sourceSection
                }
                .padding(18)
            }
            .background(Theme.bg)
            .navigationTitle(recipe.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { dismiss() }
                }
                if recipe.isCustom {
                    ToolbarItem(placement: .topBarLeading) {
                        Button(role: .destructive) {
                            showingDeleteConfirm = true
                        } label: {
                            Image(systemName: "trash")
                        }
                    }
                }
            }
            .alert("删除菜谱？", isPresented: $showingDeleteConfirm) {
                Button("取消", role: .cancel) {}
                Button("删除", role: .destructive) {
                    store.delete(recipe: recipe)
                    dismiss()
                    store.flash("已删除「\(recipe.name)」")
                }
            } message: {
                Text("删除后不可恢复，自定义菜谱将从发现页移除。")
            }
        }
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 0) {
            FoodBadge(text: recipe.name, color: Color(hex: recipe.category.hexColor), size: 56)
                .font(.system(size: 25, weight: .bold))
                .padding(.bottom, 12)
            Text(recipe.name)
                .font(.system(size: 21, weight: .bold))
                .foregroundStyle(.white)
            HStack(spacing: 12) {
                Label("\(recipe.cookingMinutes) 分钟", systemImage: "clock")
                Label(recipe.difficulty, systemImage: "frying.pan")
                Label("匹配度 \(match.percentage)%", systemImage: "chart.pie.fill")
            }
            .font(.system(size: 12))
            .foregroundStyle(.white.opacity(0.85))
            .padding(.top, 6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(
            LinearGradient(colors: [Color(hex: recipe.category.hexColor),
                                     Color(hex: recipe.category.hexColor).opacity(0.78)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var ingredientsSection: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Text("所需食材")
                    .font(.system(size: 14, weight: .bold))
                Text("\(match.availableIngredients.count)/\(recipe.ingredients.count) 已有")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.muted)
            }
            VStack(spacing: 0) {
                ForEach(recipe.ingredients.sorted { $0.orderValue < $1.orderValue }, id: \.uuid) { ingredient in
                    let has = match.availableIngredients.contains(ingredient.name)
                    HStack(spacing: 10) {
                        FoodBadge(text: ingredient.name,
                                  color: has ? Color(hex: "8A8177") : Color(hex: "C9C2B8"),
                                  size: 24)
                        Text(ingredient.name)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(has ? Theme.ink : Theme.muted)
                        Spacer()
                        Text(has ? "已有" : "缺少")
                            .font(.system(size: 10.5, weight: .semibold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(has ? Color(hex: "E6F1E6") : Color(hex: "FBE8E5")))
                            .foregroundStyle(has ? Color(hex: "4A7A4A") : Color(hex: "A6493D"))
                    }
                    .padding(.vertical, 8)
                    if ingredient.uuid != recipe.ingredients.last?.uuid {
                        Divider().opacity(0.5)
                    }
                }
            }
            .padding(.horizontal, 13)
            .card(padding: 4)
        }
    }

    @ViewBuilder
    private var toolsSection: some View {
        if !recipe.tools.isEmpty {
            VStack(alignment: .leading, spacing: 9) {
                HStack {
                    Text("所需厨具")
                        .font(.system(size: 14, weight: .bold))
                    Text("\(match.availableTools.count)/\(recipe.tools.count) 已有")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.muted)
                }
                VStack(spacing: 0) {
                    ForEach(recipe.tools, id: \.uuid) { tool in
                        let has = match.availableTools.contains(tool.name)
                        HStack(spacing: 10) {
                            FoodBadge(text: tool.name,
                                      color: has ? Theme.cold : Color(hex: "C9C2B8"),
                                      size: 24)
                            Text(tool.name)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(has ? Theme.ink : Theme.muted)
                            Spacer()
                            Text(has ? "已有" : "缺少")
                                .font(.system(size: 10.5, weight: .semibold))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Capsule().fill(has ? Color(hex: "E6F1E6") : Color(hex: "FBE8E5")))
                                .foregroundStyle(has ? Color(hex: "4A7A4A") : Color(hex: "A6493D"))
                        }
                        .padding(.vertical, 8)
                    }
                }
                .padding(.horizontal, 13)
                .card(padding: 4)
            }
        }
    }

    /// 解析 detailJSON（内置菜谱的四段详情）
    private var detail: RecipeDetail? {
        guard !recipe.detailJSON.isEmpty,
              let data = recipe.detailJSON.data(using: .utf8),
              let decoded = try? JSONDecoder().decode(RecipeDetail.self, from: data) else {
            return nil
        }
        return decoded
    }

    @ViewBuilder
    private var detailSections: some View {
        if let d = detail {
            // 简介
            if !d.description.isEmpty {
                Text(d.description)
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.ink2)
                    .lineSpacing(4)
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(hex: "F6F3EE"))
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            }

            // ② 材料处理过程
            if !d.prep.isEmpty {
                detailBlock(title: "材料处理", count: "\(d.prep.count) 步") {
                    ForEach(d.prep.sorted { $0.order < $1.order }, id: \.self) { p in
                        detailStepRow(text: p.text, duration: p.duration, heat: nil, cue: nil)
                    }
                }
            }

            // ③ 调味配比
            if !d.ratios.isEmpty {
                VStack(alignment: .leading, spacing: 9) {
                    HStack {
                        Text("调味配比").font(.system(size: 14, weight: .bold))
                        Text("\(d.ratios.count) 组").font(.system(size: 11)).foregroundStyle(Theme.muted)
                    }
                    ForEach(d.ratios, id: \.self) { ratio in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(ratio.name).font(.system(size: 12, weight: .semibold))
                            HStack(spacing: 5) {
                                ForEach(ratio.parts, id: \.self) { part in
                                    Text(part)
                                        .font(.system(size: 11))
                                        .padding(.horizontal, 7).padding(.vertical, 4)
                                        .background(Color(hex: "EFE9DE"))
                                        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                                }
                            }
                        }
                        .padding(11)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(hex: "FAF7F2"))
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                }
            }

            // ④ 烹饪要求（带火候/时长/判断标准标注）
            if !d.cooking.isEmpty {
                detailBlock(title: "烹饪步骤", count: "\(d.cooking.count) 步") {
                    ForEach(d.cooking.sorted { $0.order < $1.order }, id: \.self) { c in
                        detailStepRow(text: c.text, duration: c.duration, heat: c.heat, cue: c.cue)
                    }
                }
            }

            // 注意事项
            if !d.notes.isEmpty {
                detailBlock(title: "关键提示", count: nil) {
                    ForEach(d.notes, id: \.self) { note in
                        Text("· \(note)")
                            .font(.system(size: 12))
                            .foregroundStyle(Theme.ink2)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var sourceSection: some View {
        if let d = detail {
            VStack(alignment: .leading, spacing: 4) {
                Text("菜谱来源：HowToCook（Unlicense 公有领域）")
                if d.needsReview {
                    Text("部分用量以原文表达为准，建议核对来源后再下锅。")
                        .foregroundStyle(Color(hex: "A6522B"))
                }
            }
            .font(.system(size: 10))
            .foregroundStyle(Theme.muted)
            .padding(.top, 4)
        }
    }

    private func detailBlock<Content: View>(title: String, count: String?,
                                            @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Text(title).font(.system(size: 14, weight: .bold))
                if let count { Text(count).font(.system(size: 11)).foregroundStyle(Theme.muted) }
            }
            VStack(alignment: .leading, spacing: 10) { content() }
        }
    }

    private func detailStepRow(text: String, duration: String?, heat: String?, cue: String?) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text(text)
                .font(.system(size: 12.5))
                .foregroundStyle(Theme.ink2)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            VStack(alignment: .trailing, spacing: 3) {
                if let heat {
                    Text(heatLabel(heat)).font(.system(size: 10, weight: .semibold))
                        .padding(.horizontal, 6).padding(.vertical, 3)
                        .background(Color(hex: "F6E3D8"))
                        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                        .foregroundStyle(Color(hex: "A6522B"))
                }
                if let duration {
                    Text(duration).font(.system(size: 10))
                        .padding(.horizontal, 6).padding(.vertical, 3)
                        .background(Color(hex: "EFE9DE"))
                        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                }
                if let cue {
                    Text(cue).font(.system(size: 10))
                        .padding(.horizontal, 6).padding(.vertical, 3)
                        .background(Color(hex: "E2EFE2"))
                        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                        .foregroundStyle(Color(hex: "3E7048"))
                }
            }
        }
    }

    private func heatLabel(_ heat: String) -> String {
        switch heat {
        case "high": return "大火"
        case "medium": return "中火"
        case "medium-low": return "中小火"
        case "low": return "小火"
        case "off": return "关火"
        default: return heat
        }
    }

    private var stepsSection: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack {
                Text("制作步骤")
                    .font(.system(size: 14, weight: .bold))
                Text("\(recipe.steps.count) 步")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.muted)
            }
            VStack(alignment: .leading, spacing: 12) {
                ForEach(recipe.steps.sorted { $0.order < $1.order }) { step in
                    HStack(alignment: .top, spacing: 11) {
                        Text("\(step.order + 1)")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 22, height: 22)
                            .background(Circle().fill(Theme.ink))
                        Text(step.detail)
                            .font(.system(size: 13))
                            .foregroundStyle(Theme.ink2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }
}

// MARK: - 排序辅助

extension RecipeIngredient {
    /// 用于稳定排序（SwiftData 关系数组无序保证）
    var orderValue: Int {
        // 用领域主键 uuid 比较；id 是 SwiftData 的 PersistentIdentifier，类型不同。
        let idx = recipe?.ingredients.firstIndex(where: { $0.uuid == self.uuid }) ?? 0
        return idx
    }
}
