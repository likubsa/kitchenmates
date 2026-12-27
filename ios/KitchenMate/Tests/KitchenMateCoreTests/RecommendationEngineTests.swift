import SwiftData
import XCTest

#if canImport(KitchenMateCore)
@testable import KitchenMateCore
#else
@testable import KitchenMate
#endif

/// 推荐引擎测试
///
/// 引擎是纯函数，测试重点是**把匹配度公式钉死**：
/// 匹配度 = (已有食材×1.0 + 已有厨具×0.5) / (总食材×1.0 + 总厨具×0.5) × 100%
@MainActor
final class RecommendationEngineTests: XCTestCase {

    private var env: TestEnvironment!
    private let engine = RecommendationEngine()

    override func setUpWithError() throws {
        env = try TestEnvironment()
    }

    override func tearDownWithError() throws {
        env = nil
    }

    // MARK: - 构造辅助

    private func makeRecipe(
        name: String = "测试菜",
        ingredients: [(String, IngredientSource)] = [],
        tools: [String] = [],
        minutes: Int = 20
    ) -> Recipe {
        let recipe = Recipe(name: name, cookingMinutes: minutes)

        // 先把子模型放进上下文，再建立关系 —— 与 App 内SeedData 的写法一致
        let ingredientModels = ingredients.map { ingredientName, source in
            let ingredient = RecipeIngredient(name: ingredientName, sourceKind: source)
            env.context.insert(ingredient)
            return ingredient
        }
        let toolModels = tools.map { toolName in
            let tool = RecipeTool(name: toolName)
            env.context.insert(tool)
            return tool
        }
        recipe.ingredients = ingredientModels
        recipe.tools = toolModels
        env.context.insert(recipe)
        return recipe
    }

    private func snapshot(
        fridge: Set<String> = [],
        staples: Set<String> = [],
        seasonings: Set<String> = [],
        tools: Set<String> = []
    ) -> RecommendationEngine.KitchenSnapshot {
        RecommendationEngine.KitchenSnapshot(
            fridgeItems: fridge,
            staples: staples,
            seasonings: seasonings,
            tools: tools
        )
    }

    // MARK: - 匹配度公式

    func testAllIngredientsAndToolsPresentScores100() {
        let recipe = makeRecipe(
            ingredients: [("番茄", .fridge), ("鸡蛋", .fridge)],
            tools: ["炒锅"]
        )
        let match = engine.evaluate(
            recipe,
            snapshot: snapshot(fridge: ["番茄", "鸡蛋"], tools: ["炒锅"])
        )

        XCTAssertEqual(match.percentage, 100)
        XCTAssertTrue(match.isReady)
        XCTAssertTrue(match.missingIngredients.isEmpty)
        XCTAssertTrue(match.missingTools.isEmpty)
        XCTAssertEqual(match.tier, .ready)
    }

    /// 厨具按 50% 折算：1 食材 + 1 厨具，缺厨具 → 1 / 1.5 = 66.67% → 67%
    func testMissingToolCountsHalfWeight() {
        let recipe = makeRecipe(ingredients: [("鸡蛋", .fridge)], tools: ["炒锅"])
        let match = engine.evaluate(recipe, snapshot: snapshot(fridge: ["鸡蛋"]))

        XCTAssertEqual(match.percentage, 67)
        XCTAssertEqual(match.missingTools, ["炒锅"])
        XCTAssertFalse(match.isReady)
        // 缺 1 项 → 差一点
        XCTAssertEqual(match.tier, .almost)
    }

    /// 缺 2 项食材 + 1 项厨具：(0 + 0) / (2 + 0.5) = 0%
    func testMissingEverythingScoresZero() {
        let recipe = makeRecipe(ingredients: [("番茄", .fridge)], tools: ["烤箱"])
        let match = engine.evaluate(recipe, snapshot: snapshot())

        XCTAssertEqual(match.percentage, 0)
        XCTAssertEqual(match.lackCount, 2)
        XCTAssertEqual(match.tier, .almost)
    }

    /// 缺 3 项以上 → 灵感档
    func testThreeOrMoreLacksIsIdeaTier() {
        let recipe = makeRecipe(
            ingredients: [("番茄", .fridge), ("鸡蛋", .fridge), ("盐", .seasoning)],
            tools: ["烤箱"]
        )
        let match = engine.evaluate(recipe, snapshot: snapshot())

        XCTAssertEqual(match.lackCount, 4)
        XCTAssertEqual(match.tier, .idea)
    }

    /// 食材按来源分别匹配：调味品来源的食材不能用冰箱里的同名食材顶替
    func testIngredientSourceIsRespected() {
        let recipe = makeRecipe(ingredients: [("盐", .seasoning)])
        let fromFridgeOnly = engine.evaluate(
            recipe,
            snapshot: snapshot(fridge: ["盐"])
        )
        XCTAssertEqual(fromFridgeOnly.percentage, 0)
        XCTAssertTrue(fromFridgeOnly.missingIngredients.contains("盐"))

        let fromSeasoning = engine.evaluate(
            recipe,
            snapshot: snapshot(seasonings: ["盐"])
        )
        XCTAssertEqual(fromSeasoning.percentage, 100)
    }

    /// 缺失的调味品应给出替代建议
    func testMissingIngredientProvidesSubstitution() {
        let recipe = makeRecipe(ingredients: [("香醋", .seasoning)])
        let match = engine.evaluate(recipe, snapshot: snapshot())

        XCTAssertEqual(match.substitutions["香醋"], "白醋或柠檬汁")
    }

    func testAvailableIngredientHasNoSubstitution() {
        let recipe = makeRecipe(ingredients: [("香醋", .seasoning)])
        let match = engine.evaluate(recipe, snapshot: snapshot(seasonings: ["香醋"]))

        XCTAssertTrue(match.substitutions.isEmpty)
        XCTAssertEqual(match.availableIngredients, ["香醋"])
    }

    // MARK: - 快照构建

    /// 数量为 0 的食材不算「已有」；未拥有的厨具/调料也不算
    func testSnapshotFiltersEmptyAndNotOwned() {
        let emptyFood = FoodItem(name: "鸡蛋", quantity: 0)
        let realFood = FoodItem(name: "番茄", quantity: 2)
        let ownedTool = KitchenItem(name: "炒锅", kind: .cookware, isOwned: true)
        let unownedTool = KitchenItem(name: "蒸锅", kind: .cookware, isOwned: false)
        let seasoning = KitchenItem(name: "盐", kind: .seasoning, isOwned: true)
        let staple = KitchenItem(name: "大米", kind: .staple, isOwned: true)

        let snap = RecommendationEngine.snapshot(
            foodItems: [emptyFood, realFood],
            kitchenItems: [ownedTool, unownedTool, seasoning, staple]
        )

        XCTAssertEqual(snap.fridgeItems, ["番茄"])
        XCTAssertEqual(snap.tools, ["炒锅"])
        XCTAssertEqual(snap.seasonings, ["盐"])
        XCTAssertEqual(snap.staples, ["大米"])
    }

    // MARK: - 排序与筛选

    func testRankPutsReadyRecipesFirst() {
        let ready = makeRecipe(
            name: "能做的",
            ingredients: [("鸡蛋", .fridge)],
            tools: ["炒锅"]
        )
        // 缺一把蒸锅 → 差一点
        let almost = makeRecipe(
            name: "差一点的",
            ingredients: [("鸡蛋", .fridge), ("番茄", .fridge)],
            tools: ["炒锅", "蒸锅"]
        )
        // 缺 4 项 → 灵感
        let idea = makeRecipe(
            name: "缺很多的",
            ingredients: [("羊排", .fridge), ("松露", .fridge), ("鱼子酱", .fridge)],
            tools: ["分子料理机"]
        )

        let ranked = engine.rank(
            recipes: [idea, almost, ready],
            snapshot: snapshot(fridge: ["鸡蛋", "番茄"], tools: ["炒锅"])
        )

        XCTAssertEqual(ranked.map { $0.recipe.name }, ["能做的", "差一点的", "缺很多的"])
    }

    /// 发现页按匹配度严格递减：即使缺口更多，匹配度更高的也必须排在前面（与 Demo 一致）
    func testRankOrdersByPercentageFirst() {
        let highPctMoreLack = makeRecipe(
            name: "高匹配多缺口",
            ingredients: [("鸡蛋", .fridge), ("番茄", .fridge), ("土豆", .fridge),
                          ("胡萝卜", .fridge), ("青椒", .fridge)]
        )
        let lowPctLessLack = makeRecipe(
            name: "低匹配少缺口",
            ingredients: [("鸡蛋", .fridge), ("松露", .fridge)]
        )

        let ranked = engine.rank(
            recipes: [lowPctLessLack, highPctMoreLack],
            snapshot: snapshot(fridge: ["鸡蛋", "番茄", "土豆"])
        )

        XCTAssertEqual(ranked.map(\.percentage), [60, 50])
        XCTAssertEqual(ranked.map(\.lackCount), [2, 1])
        XCTAssertEqual(ranked.map { $0.recipe.name }, ["高匹配多缺口", "低匹配少缺口"])
        XCTAssertEqual(ranked.map(\.percentage), ranked.map(\.percentage).sorted(by: >))
    }

    func testRankBreaksTieByShorterCookingTime() {
        let slow = makeRecipe(name: "慢炖", ingredients: [("鸡蛋", .fridge)], minutes: 90)
        let fast = makeRecipe(name: "快手", ingredients: [("鸡蛋", .fridge)], minutes: 10)

        let ranked = engine.rank(
            recipes: [slow, fast],
            snapshot: snapshot(fridge: ["鸡蛋"])
        )

        XCTAssertEqual(ranked.map { $0.recipe.name }, ["快手", "慢炖"])
    }

    func testFilters() {
        let ready = makeRecipe(name: "能做的", ingredients: [("鸡蛋", .fridge)])
        let almost = makeRecipe(
            name: "差一点的",
            ingredients: [("鸡蛋", .fridge), ("番茄", .fridge)]
        )
        let matches = engine.rank(
            recipes: [ready, almost],
            snapshot: snapshot(fridge: ["鸡蛋"])
        )

        XCTAssertEqual(engine.apply(.readyOnly, to: matches).count, 1)
        XCTAssertEqual(engine.apply(.almostReady, to: matches).count, 1)
        XCTAssertEqual(engine.apply(.all, to: matches).count, 2)
        XCTAssertEqual(engine.apply(.category(.dish), to: matches).count, 2)
        XCTAssertEqual(engine.apply(.category(.soup), to: matches).count, 0)
    }

    // MARK: - 模糊搜索

    func testSearchByRecipeName() {
        let broccoli = makeRecipe(name: "蒜蓉西兰花", ingredients: [])
        let soup = makeRecipe(name: "番茄蛋汤", ingredients: [])
        XCTAssertEqual(engine.search(query: "西兰花", in: [broccoli, soup]).map(\.name), ["蒜蓉西兰花"])
    }

    func testSearchByIngredient() {
        let withBroccoli = makeRecipe(name: "清炒时蔬", ingredients: [("西兰花", .fridge)])
        let without = makeRecipe(name: "红烧肉", ingredients: [("五花肉", .fridge)])
        XCTAssertEqual(engine.search(query: "西兰花", in: [withBroccoli, without]).map(\.name), ["清炒时蔬"])
    }

    func testSearchMultiTokenAndSemantics() {
        // “西兰花 汤”：两个词都要命中（分别来自食材与详情分类）
        let target = makeRecipe(name: "家常汤", ingredients: [("西兰花", .fridge)])
        let onlyBroccoli = makeRecipe(name: "清炒西兰花", ingredients: [])
        let onlySoup = makeRecipe(name: "紫菜汤", ingredients: [])
        let found = engine.search(query: "西兰花 汤", in: [target, onlyBroccoli, onlySoup])
        XCTAssertEqual(found.map(\.name), ["家常汤"])
    }

    func testSearchIsCaseInsensitiveAndEmptyQueryReturnsAll() {
        let a = makeRecipe(name: "Tomato Soup", ingredients: [])
        XCTAssertEqual(engine.search(query: "tomato", in: [a]).count, 1)
        XCTAssertEqual(engine.search(query: "  ", in: [a]).count, 1)
    }
}
