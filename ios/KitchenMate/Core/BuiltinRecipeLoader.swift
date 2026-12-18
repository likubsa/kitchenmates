import Foundation
import SwiftData

/// 内置菜谱加载器。
///
/// 数据源：HowToCook（Anduin2017/HowToCook，Unlicense 公有领域），
/// 由 tools/import_recipes.py 在构建期转换成 recipes.json 随 App 打包。
/// 加载完全本地：读 bundle 资源 → 解析 → 写入 SwiftData，不联网。
enum BuiltinRecipeLoader {

    /// bundle 中菜谱数据文件名
    static let resourceName = "recipes"
    static let resourceExt = "json"

    /// 一条导入菜谱的原始结构（与 recipes.json 字段一一对应）
    private struct RawRecipe: Decodable {
        let id: String
        let name: String
        let category: String
        let categoryLabel: String
        let description: String
        let difficulty: Int?
        let calories: Int?
        let ingredients: [RawIngredient]
        let optionalIngredients: [RawIngredient]
        let prep: [RawStep]
        let ratios: [RawRatio]
        let cooking: [RawStep]
        let notes: [String]
        let needsReview: Bool
        let sourceUrl: String

        struct RawIngredient: Decodable {
            let name: String
            let quantity: String?
            let unit: String?
            let kind: String
            let optional: Bool
        }
        struct RawStep: Decodable {
            let order: Int
            let text: String
            let version: String?
            let heat: String?
            let duration: String?
            let cue: String?
        }
        struct RawRatio: Decodable {
            let name: String
            let parts: [String]
            let source: String?
        }
    }

    private struct RawFile: Decodable {
        let recipes: [RawRecipe]
    }

    /// 加载结果统计，供 UI/日志展示
    struct Outcome {
        let inserted: Int
        let skipped: Int
        let failed: Int
    }

    /// 从 App bundle 读取并导入内置菜谱。
    /// - 只有当前菜谱库为空时才导入（避免覆盖用户的自定义菜谱）
    /// - 导入失败不抛异常，保证 App 仍能启动
    @MainActor
    static func installIfNeeded(context: ModelContext) -> Outcome {
        let existing = (try? context.fetchCount(FetchDescriptor<Recipe>())) ?? 0
        if existing > 0 {
            return Outcome(inserted: 0, skipped: 0, failed: 0)
        }

        guard let url = Bundle.main.url(forResource: resourceName, withExtension: resourceExt),
              let data = try? Data(contentsOf: url),
              let file = try? JSONDecoder().decode(RawFile.self, from: data) else {
            print("[KitchenMate] 内置菜谱资源缺失或解析失败")
            return Outcome(inserted: 0, skipped: 0, failed: 0)
        }

        var inserted = 0
        var skipped = 0
        var failed = 0
        let encoder = JSONEncoder()

        for raw in file.recipes {
            // 名称/食材/步骤缺失的条目跳过，不进库
            guard !raw.name.isEmpty,
                  !raw.ingredients.isEmpty,
                  !raw.cooking.isEmpty else {
                skipped += 1
                continue
            }

            let category = mapCategory(raw.category)
            let minutes = estimateMinutes(raw)
            let recipe = Recipe(
                name: raw.name,
                category: category,
                cookingMinutes: minutes,
                difficulty: difficultyLabel(raw.difficulty),
                isCustom: false
            )

            // 四段详情 → JSON Blob
            let detail = RecipeDetail(
                description: raw.description,
                difficulty: raw.difficulty,
                calories: raw.calories,
                categoryLabel: raw.categoryLabel,
                ingredients: raw.ingredients.map {
                    RecipeDetail.Ingredient(name: $0.name, quantity: $0.quantity,
                                            unit: $0.unit, kind: $0.kind, optional: $0.optional)
                },
                optionalIngredients: raw.optionalIngredients.map {
                    RecipeDetail.Ingredient(name: $0.name, quantity: $0.quantity,
                                            unit: $0.unit, kind: $0.kind, optional: $0.optional)
                },
                prep: raw.prep.map { toStep($0) },
                ratios: raw.ratios.map {
                    RecipeDetail.Ratio(name: $0.name, parts: $0.parts, source: $0.source)
                },
                cooking: raw.cooking.map { toStep($0) },
                notes: raw.notes,
                needsReview: raw.needsReview,
                sourceUrl: raw.sourceUrl
            )
            if let json = try? encoder.encode(detail),
               let jsonString = String(data: json, encoding: .utf8) {
                recipe.detailJSON = jsonString
            }

            // 引擎匹配用：食材与厨具分离，可选材料不参与匹配
            let matching = raw.ingredients.filter { !$0.optional }
            for ing in matching where ing.kind != "tool" {
                let ri = RecipeIngredient(name: ing.name, sourceKind: sourceKind(for: ing.name))
                ri.recipe = recipe
                context.insert(ri)
            }
            for tool in matching where tool.kind == "tool" {
                let rt = RecipeTool(name: tool.name)
                rt.recipe = recipe
                context.insert(rt)
            }
            // 烹饪步骤（默认版本，按序号）
            let defaultSteps = raw.cooking
                .filter { $0.version == "default" || $0.version == nil }
                .isEmpty ? raw.cooking : raw.cooking.filter { $0.version == "default" || $0.version == nil }
            for (i, step) in defaultSteps.sorted(by: { $0.order < $1.order }).enumerated() {
                let rs = RecipeStep(order: i, detail: step.text)
                rs.recipe = recipe
                context.insert(rs)
            }

            context.insert(recipe)
            inserted += 1
        }

        do {
            try context.save()
        } catch {
            print("[KitchenMate] 内置菜谱落库失败: \(error.localizedDescription)")
            failed = inserted
        }
        return Outcome(inserted: inserted, skipped: skipped, failed: failed)
    }

    // MARK: - 映射辅助

    private static func toStep(_ raw: RawRecipe.RawStep) -> RecipeDetail.Step {
        RecipeDetail.Step(order: raw.order, text: raw.text, version: raw.version,
                          heat: raw.heat, duration: raw.duration, cue: raw.cue)
    }

    private static func mapCategory(_ raw: String) -> RecipeCategory {
        switch raw {
        case "soup": return .soup
        case "dessert", "drink": return .dessert
        default: return .dish
        }
    }

    private static func difficultyLabel(_ stars: Int?) -> String {
        guard let n = stars else { return "普通" }
        return n <= 2 ? "简单" : (n == 3 ? "中等" : "较难")
    }

    private static func estimateMinutes(_ raw: RawRecipe) -> Int {
        if let m = raw.description.range(of: #"(\d+)\s*分钟"#, options: .regularExpression) {
            let digits = raw.description[m].filter { $0.isNumber }
            if let n = Int(digits), n > 0 { return n }
        }
        if let m = raw.description.range(of: #"(\d+)\s*小时"#, options: .regularExpression) {
            let digits = raw.description[m].filter { $0.isNumber }
            if let n = Int(digits), n > 0 { return n * 60 }
        }
        return max(10, raw.cooking.count * 4)
    }

    private static func sourceKind(for name: String) -> IngredientSource {
        let seasonings = ["盐", "糖", "酱油", "生抽", "老抽", "醋", "料酒", "鸡精", "味精",
                          "胡椒", "花椒", "八角", "淀粉", "生粉", "豆瓣酱", "蚝油", "香油",
                          "芝麻油", "植物油", "食用油", "葱", "姜", "蒜"]
        if seasonings.contains(where: { name.contains($0) }) { return .seasoning }
        return .fridge
    }
}
