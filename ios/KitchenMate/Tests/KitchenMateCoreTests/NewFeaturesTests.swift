import XCTest
@testable import KitchenMateCore

/// 第十一轮新增纯逻辑的单元测试：门型模板 + 消耗输入解析。
final class NewFeaturesTests: XCTestCase {

    // MARK: - 冰箱门型模板

    func testDoubleStyleHasFridgeAndFreezer() {
        let plan = FridgeStylePlan.plan(for: .double)
        XCTAssertEqual(plan?.count, 2)
        XCTAssertEqual(plan?.first?.type, .fridge)
        XCTAssertEqual(plan?.last?.type, .freezer)
    }

    func testThreeStylePutsVariableInMiddle() {
        let plan = FridgeStylePlan.plan(for: .three)
        XCTAssertEqual(plan?.count, 3)
        XCTAssertEqual(plan?[0].type, .fridge)
        XCTAssertEqual(plan?[1].type, .variable)
        XCTAssertEqual(plan?[2].type, .freezer)
    }

    func testFourAndFrenchAreVerticalCompartments() {
        // 十字四门/法式多门是上冷藏下抽屉，必须是多个纵向间室
        XCTAssertEqual(FridgeStylePlan.plan(for: .four)?.count, 3)
        XCTAssertEqual(FridgeStylePlan.plan(for: .french)?.count, 3)
        XCTAssertEqual(FridgeStylePlan.plan(for: .japanese)?.count, 5)
    }

    func testSideBySideDoorsHaveLeftRight() {
        let plan = FridgeStylePlan.plan(for: .sideBySide)
        let sides = plan?.flatMap { $0.doors.map(\.side) } ?? []
        XCTAssertTrue(sides.contains(.left))
        XCTAssertTrue(sides.contains(.right))
    }

    func testCustomStyleKeepsCurrentStructure() {
        XCTAssertNil(FridgeStylePlan.plan(for: .custom))
    }

    func testEveryBuiltinStyleHasNonEmptyPlan() {
        for style in FridgeStyle.allCases where style != .custom {
            let plan = FridgeStylePlan.plan(for: style)
            XCTAssertNotNil(plan, "\(style) 应有模板")
            XCTAssertFalse(plan?.isEmpty ?? true, "\(style) 模板不应为空")
        }
    }

    func testNewDoorShelfUsesUpMiddleDownNaming() {
        XCTAssertEqual(FridgeStylePlan.nextDoorShelfName(existing: []).name, "上门格")
        XCTAssertEqual(FridgeStylePlan.nextDoorShelfName(existing: ["上门格"]).name, "下门格")
        let third = FridgeStylePlan.nextDoorShelfName(existing: ["上门格", "下门格"])
        XCTAssertEqual(third.name, "中门格")
        XCTAssertEqual(third.insertAt, 1)
    }

    // MARK: - 消耗输入解析

    func testChineseNumberParsing() {
        XCTAssertEqual(ConsumeParser.number("三"), 3)
        XCTAssertEqual(ConsumeParser.number("两"), 2)
        XCTAssertEqual(ConsumeParser.number("十二"), 12)
        XCTAssertEqual(ConsumeParser.number("二十"), 20)
        XCTAssertEqual(ConsumeParser.number("半"), 0.5)
        XCTAssertEqual(ConsumeParser.number("200"), 200)
    }

    func testParseEggs() throws {
        let seg = try XCTUnwrap(ConsumeParser.parse("三个鸡蛋"))
        XCTAssertEqual(seg.qty, 3)
        XCTAssertEqual(seg.unit, "个")
        XCTAssertEqual(seg.name, "鸡蛋")
        XCTAssertFalse(seg.isPartial)
    }

    func testParseNameFirst() throws {
        let seg = try XCTUnwrap(ConsumeParser.parse("鸡蛋3个"))
        XCTAssertEqual(seg.qty, 3)
        XCTAssertEqual(seg.name, "鸡蛋")
    }

    func testParseWeight() throws {
        let seg = try XCTUnwrap(ConsumeParser.parse("200克鸡胸肉"))
        XCTAssertEqual(seg.qty, 200)
        XCTAssertEqual(seg.unit, "克")
        XCTAssertEqual(seg.name, "鸡胸肉")
    }

    func testParseWithoutQuantityIsPartial() throws {
        let seg = try XCTUnwrap(ConsumeParser.parse("鸡蛋"))
        XCTAssertEqual(seg.qty, 1)
        XCTAssertTrue(seg.isPartial)
    }

    func testParseMultipleSegments() {
        let segs = ConsumeParser.parseAll("三个鸡蛋，两根黄瓜")
        XCTAssertEqual(segs.count, 2)
        XCTAssertEqual(segs.first?.name, "鸡蛋")
        XCTAssertEqual(segs.last?.name, "黄瓜")
    }

    func testWeightConversion() {
        let conv = ConsumeParser.convert(qty: 0.5, from: "斤", to: "克")
        XCTAssertTrue(conv.ok)
        XCTAssertEqual(conv.value, 250)
        XCTAssertTrue(conv.note.contains("1斤 = 500克"))
    }

    func testSynonymUnitStillWarns() {
        let conv = ConsumeParser.convert(qty: 3, from: "个", to: "枚")
        XCTAssertTrue(conv.ok)
        XCTAssertEqual(conv.value, 3)
        XCTAssertTrue(conv.note.contains("请核对"))
    }

    func testIncompatibleUnitIsRejected() {
        let conv = ConsumeParser.convert(qty: 2, from: "个", to: "克")
        XCTAssertFalse(conv.ok)
        XCTAssertTrue(conv.note.contains("不能直接换算"))
    }

    func testCanonicalNameAlias() {
        XCTAssertEqual(ConsumeParser.canonicalName("番茄"), "西红柿")
        XCTAssertEqual(ConsumeParser.canonicalName("蛋"), "鸡蛋")
    }
}
