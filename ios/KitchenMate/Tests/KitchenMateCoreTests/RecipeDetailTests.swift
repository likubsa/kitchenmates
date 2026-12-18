import Foundation
import XCTest

// 同一份测试既能在 SPM 包（模块名 KitchenMateCore）里跑，也能在 Xcode App target 里跑。
#if canImport(KitchenMateCore)
@testable import KitchenMateCore
#else
@testable import KitchenMate
#endif

/// 内置菜谱四段详情的编解码测试。
///
/// 详情以 JSON Blob 存在 Recipe.detailJSON，若编解码失败，
/// 详情页会整段空白。这里用真实结构验证往返一致性。
final class RecipeDetailTests: XCTestCase {

    private func sampleJSON() -> String {
        """
        {
          "description": "川味名菜，糊辣荔枝味。",
          "difficulty": 4,
          "calories": 1790,
          "categoryLabel": "荤菜",
          "ingredients": [
            {"name":"鸡腿肉","quantity":"350","unit":"g","kind":"ingredient","optional":false},
            {"name":"生抽","quantity":"10","unit":"g","kind":"seasoning","optional":false}
          ],
          "optionalIngredients": [
            {"name":"莴笋","quantity":"250","unit":"g","kind":"ingredient","optional":true}
          ],
          "prep": [
            {"order":1,"text":"鸡腿去骨切丁","version":"default","heat":null,"duration":"10 分钟","cue":"控干"}
          ],
          "ratios": [
            {"name":"宫保汁","parts":["生抽 10g","香醋 5g","糖 2g"],"source":"计算章节"}
          ],
          "cooking": [
            {"order":1,"text":"大火煎鸡丁","version":"default","heat":"high","duration":"30s","cue":"变白"}
          ],
          "notes": ["辣椒依个人口味酌量添加"],
          "needsReview": false,
          "sourceUrl": "https://github.com/Anduin2017/HowToCook"
        }
        """
    }

    func testDecodeFourSections() throws {
        let data = try XCTUnwrap(sampleJSON().data(using: .utf8))
        let detail = try JSONDecoder().decode(RecipeDetail.self, from: data)

        XCTAssertEqual(detail.ingredients.count, 2)
        XCTAssertEqual(detail.ingredients.first?.name, "鸡腿肉")
        XCTAssertEqual(detail.ingredients.first?.quantity, "350")
        XCTAssertEqual(detail.optionalIngredients.first?.optional, true)
        XCTAssertEqual(detail.prep.first?.duration, "10 分钟")
        XCTAssertEqual(detail.ratios.first?.parts.count, 3)
        XCTAssertEqual(detail.cooking.first?.heat, "high")
        XCTAssertEqual(detail.cooking.first?.cue, "变白")
        XCTAssertEqual(detail.notes.count, 1)
        XCTAssertFalse(detail.needsReview)
    }

    func testEncodeDecodeRoundTrip() throws {
        let original = try JSONDecoder().decode(
            RecipeDetail.self,
            from: XCTUnwrap(sampleJSON().data(using: .utf8))
        )
        let encoded = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(RecipeDetail.self, from: encoded)

        XCTAssertEqual(decoded, original, "四段详情编解码往返后应完全一致")
    }

    func testOptionalValuesSurviveRoundTrip() throws {
        let original = try JSONDecoder().decode(
            RecipeDetail.self,
            from: XCTUnwrap(sampleJSON().data(using: .utf8))
        )
        let encoded = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(RecipeDetail.self, from: encoded)
        XCTAssertEqual(decoded.difficulty, 4)
        XCTAssertEqual(decoded.calories, 1790)
        XCTAssertEqual(decoded.cooking.first?.heat, "high")
        // 处理步骤没有火候（切配类），nil 应保留
        XCTAssertNil(decoded.prep.first?.heat)
    }

    func testEmptySectionsAreAllowed() throws {
        // 简单菜谱没有配比/处理段，空数组应能正常解码
        let json = """
        {"description":"","difficulty":null,"calories":null,"categoryLabel":"素菜",
         "ingredients":[],"optionalIngredients":[],"prep":[],"ratios":[],"cooking":[],
         "notes":[],"needsReview":false,"sourceUrl":""}
        """
        let detail = try JSONDecoder().decode(RecipeDetail.self, from: XCTUnwrap(json.data(using: .utf8)))
        XCTAssertTrue(detail.ratios.isEmpty)
        XCTAssertNil(detail.difficulty)
    }
}
