import SwiftUI
import SwiftData

// MARK: - 发现页（推荐）

struct DiscoverView: View {
    @Environment(KitchenStore.self) private var store
    @Environment(NetworkMonitor.self) private var network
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
                networkBanner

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

    private var networkBanner: some View {
        Group {
            if network.isOnline {
                HintBanner(icon: "wifi",
                          text: "已联网 · 云端菜谱库已同步，本地规则 + 云端精选共同排序",
                          tint: Color(hex: "40704A"),
                          background: Color(hex: "E6F1E6"))
            } else {
                HintBanner(icon: "wifi.slash",
                          text: "离线模式 · 使用本地菜谱库与本地规则引擎",
                          tint: Color(hex: "8E6220"),
                          background: Color(hex: "FCF0DF"))
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 4)
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "frying.pan")
                .font(.system(size: 36, weight: .light))
                .foregroundStyle(Theme.muted)
            Text("这个筛选下暂时没有菜谱")
                .font(.system(size: 15, weight: .semibold))
            Text("换个分类看看，或新增自己的菜谱")
                .font(.system(size: 12.5))
                .foregroundStyle(Theme.muted)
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
                                  text: "还缺 \(match.lackCount) 样：\(match.missingIngredients + match.missingTools).joined(separator: "、")",
                                  tint: Color(hex: "8E6220"),
                                  background: Color(hex: "FCF0DF"))
                    }

                    ingredientsSection
                    toolsSection
                    stepsSection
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
                            store.delete(recipe: recipe)
                            dismiss()
                        } label: {
                            Image(systemName: "trash")
                        }
                    }
                }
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
        let idx = recipe?.ingredients.firstIndex(where: { $0.uuid == id }) ?? 0
        return idx
    }
}
