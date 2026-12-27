import Foundation

// MARK: - 匹配结果

/// 单个菜谱与当前厨房状态的匹配结果
struct RecipeMatch {
    let recipe: Recipe
    /// 匹配度百分比 0...100
    let percentage: Int
    /// 已具备的食材名
    let availableIngredients: [String]
    /// 缺失的食材名
    let missingIngredients: [String]
    /// 已具备的厨具名
    let availableTools: [String]
    /// 缺失的厨具名
    let missingTools: [String]
    /// 缺失项的建议替代品
    let substitutions: [String: String]

    /// 缺口总数（食材 + 厨具）
    var lackCount: Int { missingIngredients.count + missingTools.count }
    var isReady: Bool { lackCount == 0 }
    /// 只差一样
    var isAlmostReady: Bool { lackCount == 1 }

    enum Tier {
        case ready      // 现在就能做
        case almost     // 差一点
        case idea       // 灵感（还缺不少）

        var tier: Int {
            switch self {
            case .ready: return 0
            case .almost: return 1
            case .idea: return 2
            }
        }
    }

    var tier: Tier {
        if isReady { return .ready }
        if lackCount <= 2 { return .almost }
        return .idea
    }
}

// MARK: - 替代建议表

/// 缺少某食材时可用的替代品。内置于 App，离线可用。
enum SubstituteTable {
    static let mapping: [String: String] = [
        "香醋": "白醋或柠檬汁",
        "白醋": "香醋或柠檬汁",
        "淀粉": "玉米淀粉或红薯淀粉",
        "牛奶": "豆浆或燕麦奶",
        "盐": "鸡精或调味盐",
        "食用油": "橄榄油或菜籽油",
        "白糖": "蜂蜜或红糖",
        "生抽": "酱油或味极鲜",
        "大蒜": "蒜粉或姜末",
        "三文鱼": "龙利鱼或鲈鱼",
        "牛肉末": "猪肉末或鸡胸肉末",
        "虾仁": "鲜虾或冷冻虾仁",
        "排骨": "鸡翅根或五花肉",
        "鸡蛋": "鹌鹑蛋或蛋液",
        "酸奶": "牛奶加柠檬汁",
        "冷冻饺子": "速冻馄饨或手擀面",
        "柠檬": "白醋或柠檬汁",
        "紫菜": "海带或裙带菜",
        "虾皮": "虾米或干贝",
        "花生米": "葵花籽或腰果",
        "干辣椒": "辣椒粉或剁椒",
        "青椒": "彩椒或尖椒",
        "土豆": "红薯或山药",
        "胡萝卜": "白萝卜或莴笋",
        "五花肉": "猪肉或肥膘",
        "鸡胸肉": "鸡腿肉或里里脊",
        "豆腐": "嫩豆腐或豆干",
        "面粉": "糯米粉或玉米粉",
        "大米": "小米或黑米",
        "红豆": "绿豆或芸豆",
        "小葱": "大葱或香葱",
        "生菜": "油麦菜或菠菜",
        "香油": "芝麻酱或菜籽油",
        "蚝油": "鱼露或鲍鱼汁",
        "白胡椒粉": "黑胡椒粉",
        "蛋清": "全蛋或蛋白粉",
        "淡奶油": "椰浆或牛奶",
        "椰浆": "淡奶油或牛奶",
        "西米": "糯米粉或小汤圆",
        "芒果": "菠萝或香蕉",
        "冬瓜": "丝瓜或白萝卜",
        "玉米": "甜玉米粒或土豆",
        "猪肉": "牛肉或羊肉",
        "姜": "姜粉或蒜末",
        "枸杞": "红枣或葡萄干",
        "八角": "香叶或桂皮",
        "味醂": "料酒或米酒"
    ]
}

// MARK: - 推荐引擎

/// 本地规则推荐引擎。
/// 完全离线可用，不依赖任何网络请求。
struct RecommendationEngine {

    /// 构造一次"厨房快照"，避免在打分过程中反复查询数据库。
    struct KitchenSnapshot {
        /// 冰箱中所有食材名称
        var fridgeItems: Set<String> = []
        /// 常备食材（米面粮油等）
        var staples: Set<String> = []
        /// 调味品
        var seasonings: Set<String> = []
        /// 厨具
        var tools: Set<String> = []

        /// 食材来源判定：冰箱 → 常备 → 调味品
        func hasIngredient(_ name: String, source: IngredientSource) -> Bool {
            switch source {
            case .fridge: return fridgeItems.contains(name)
            case .staple: return staples.contains(name)
            case .seasoning: return seasonings.contains(name)
            }
        }
    }

    // MARK: 快照构建

    static func snapshot(
        foodItems: [FoodItem],
        kitchenItems: [KitchenItem]
    ) -> KitchenSnapshot {
        var snap = KitchenSnapshot()
        for item in foodItems where item.quantity > 0 {
            snap.fridgeItems.insert(item.name)
        }
        for kit in kitchenItems where kit.isOwned {
            switch kit.kind {
            case .staple: snap.staples.insert(kit.name)
            case .seasoning: snap.seasonings.insert(kit.name)
            case .cookware: snap.tools.insert(kit.name)
            }
        }
        return snap
    }

    // MARK: 打分

    /// 计算单个菜谱的匹配度。
    /// 权重：食材 100%，厨具按 50% 折算（缺厨具的惩罚略轻于缺食材）。
    func evaluate(_ recipe: Recipe, snapshot: KitchenSnapshot) -> RecipeMatch {
        var available: [String] = []
        var missing: [String] = []
        var substitutions: [String: String] = [:]

        for ingredient in recipe.ingredients {
            if snapshot.hasIngredient(ingredient.name, source: ingredient.sourceKind) {
                available.append(ingredient.name)
            } else {
                missing.append(ingredient.name)
                if let sub = SubstituteTable.mapping[ingredient.name] {
                    substitutions[ingredient.name] = sub
                }
            }
        }

        var availableTools: [String] = []
        var missingTools: [String] = []
        for tool in recipe.tools {
            if snapshot.tools.contains(tool.name) {
                availableTools.append(tool.name)
            } else {
                missingTools.append(tool.name)
            }
        }

        let ingredientWeight = recipe.ingredients.isEmpty ? 0 : 1.0
        let toolWeight = recipe.tools.isEmpty ? 0 : 0.5
        let total = Double(recipe.ingredients.count) * ingredientWeight
            + Double(recipe.tools.count) * toolWeight
        let got = Double(available.count) * ingredientWeight
            + Double(availableTools.count) * toolWeight

        let percentage = total == 0 ? 0 : Int((got / total * 100).rounded())

        return RecipeMatch(
            recipe: recipe,
            percentage: percentage,
            availableIngredients: available,
            missingIngredients: missing,
            availableTools: availableTools,
            missingTools: missingTools,
            substitutions: substitutions
        )
    }

    /// 批量评估并排序：匹配度高优先 → 缺口少优先 → 层级优先 → 耗时短优先 → 菜名稳定排序。
    /// 与 Demo recommend() 一致：用户看到的匹配度数字必须严格递减，避免「90% 排在 60% 后面」。
    func rank(
        recipes: [Recipe],
        snapshot: KitchenSnapshot
    ) -> [RecipeMatch] {
        recipes
            .map { evaluate($0, snapshot: snapshot) }
            .sorted { lhs, rhs in
                if lhs.percentage != rhs.percentage { return lhs.percentage > rhs.percentage }
                if lhs.lackCount != rhs.lackCount { return lhs.lackCount < rhs.lackCount }
                if lhs.tier.tier != rhs.tier.tier { return lhs.tier.tier < rhs.tier.tier }
                if lhs.recipe.cookingMinutes != rhs.recipe.cookingMinutes {
                    return lhs.recipe.cookingMinutes < rhs.recipe.cookingMinutes
                }
                return lhs.recipe.name < rhs.recipe.name
            }
    }

    /// 按筛选条件过滤推荐结果
    enum Filter: Hashable {
        case all
        case category(RecipeCategory)
        case readyOnly
        case almostReady
    }

    func apply(_ filter: Filter, to matches: [RecipeMatch]) -> [RecipeMatch] {
        switch filter {
        case .all:
            return matches
        case .category(let cat):
            return matches.filter { $0.recipe.category == cat }
        case .readyOnly:
            return matches.filter { $0.isReady }
        case .almostReady:
            return matches.filter { $0.isAlmostReady }
        }
    }

    // MARK: - 模糊搜索

    /// 多关键词模糊检索：空格分词后，每个词都必须命中（AND 语义）。
    /// 命中范围：菜名、分类、所需食材名、四段详情文本。
    /// 例："西兰花 汤" → 同时含"西兰花"与"汤/汤品"的菜谱。
    /// 搜索不涉及数据库与网络，是纯函数，可独立单测。
    func search(query: String, in recipes: [Recipe]) -> [Recipe] {
        let tokens = Self.tokenize(query)
        guard !tokens.isEmpty else { return recipes }
        return recipes.filter { recipe in
            let haystack = Self.searchableText(for: recipe)
            return tokens.allSatisfy { token in
                haystack.contains(token)
            }
        }
    }

    /// 按搜索词过滤已排序的匹配结果，保留推荐排序。
    func search(query: String, in matches: [RecipeMatch]) -> [RecipeMatch] {
        let tokens = Self.tokenize(query)
        guard !tokens.isEmpty else { return matches }
        return matches.filter { match in
            var haystack = Self.searchableText(for: match.recipe)
            // 把匹配结果里的可得/缺失食材也纳入，便于"用现有食材搜菜"
            haystack += match.availableIngredients.joined(separator: " ")
            haystack += match.missingIngredients.joined(separator: " ")
            return tokens.allSatisfy { haystack.contains($0) }
        }
    }

    /// 空白分词（兼容中英文空格与换行），统一转小写便于与语料匹配。
    private static func tokenize(_ query: String) -> [String] {
        query.lowercased()
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
    }

    /// 一条菜谱可检索的全部文本：名称、分类、食材、厨具、四段详情。
    static func searchableText(for recipe: Recipe) -> String {
        var parts: [String] = [recipe.name, recipe.category.displayName, recipe.difficulty]
        parts.append(contentsOf: recipe.ingredients.map(\.name))
        parts.append(contentsOf: recipe.tools.map(\.name))
        parts.append(contentsOf: recipe.steps.map(\.detail))
        if !recipe.detailJSON.isEmpty,
           let data = recipe.detailJSON.data(using: .utf8),
           let detail = try? JSONDecoder().decode(RecipeDetail.self, from: data) {
            parts.append(detail.description)
            parts.append(detail.categoryLabel)
            parts.append(contentsOf: detail.ingredients.map(\.name))
            parts.append(contentsOf: detail.optionalIngredients.map(\.name))
            parts.append(contentsOf: detail.prep.map(\.text))
            parts.append(contentsOf: detail.ratios.flatMap(\.parts))
            parts.append(contentsOf: detail.cooking.map(\.text))
            parts.append(contentsOf: detail.notes)
        }
        return parts.joined(separator: " ").lowercased()
    }
}
