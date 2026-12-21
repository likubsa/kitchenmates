import Foundation

/// 食材消耗快速输入的解析结果（与 Demo parseConsumeSegment 同一套规则）。
struct ConsumeSegment: Equatable, Sendable {
    let raw: String
    let name: String
    let qty: Double
    let unit: String
    var editQty: Double
    var editUnit: String
    let isPartial: Bool

    init(raw: String, name: String, qty: Double, unit: String, isPartial: Bool = false) {
        self.raw = raw
        self.name = name
        self.qty = qty
        self.unit = unit
        self.editQty = qty
        self.editUnit = unit
        self.isPartial = isPartial
    }
}

/// 数量换算结果。ok=false 时不应扣减库存。
struct ConsumeConversion: Equatable, Sendable {
    let ok: Bool
    let value: Double
    let note: String
    static func failed(_ note: String) -> ConsumeConversion {
        ConsumeConversion(ok: false, value: 0, note: note)
    }
}

/// 自然语言消耗解析。纯函数，无 SwiftData/网络依赖，可单测。
enum ConsumeParser {

    private static let cnDigit: [Character: Int] = [
        "零": 0, "〇": 0, "一": 1, "二": 2, "两": 2, "三": 3, "四": 4,
        "五": 5, "六": 6, "七": 7, "八": 8, "九": 9
    ]

    private static let unitAlias: [String: String] = [
        "个": "个", "枚": "个", "只": "个", "颗": "个", "支": "个",
        "根": "根", "条": "根", "头": "个", "把": "把", "张": "个", "片": "片",
        "盒": "盒", "袋": "袋", "瓶": "瓶", "罐": "罐", "杯": "杯", "块": "块",
        "g": "克", "克": "克", "kg": "千克", "千克": "千克", "公斤": "千克",
        "斤": "斤", "两": "两", "ml": "毫升", "毫升": "毫升", "l": "升", "升": "升"
    ]

    private static let weight: [String: Double] = ["克": 1, "千克": 1000, "斤": 500, "两": 50]
    private static let volume: [String: Double] = ["毫升": 1, "升": 1000]

    private static let aliasName: [String: String] = [
        "蛋": "鸡蛋", "鸡蛋": "鸡蛋", "番茄": "西红柿", "西红柿": "西红柿",
        "土豆": "土豆", "马铃薯": "土豆", "白菜": "大白菜", "五花": "五花肉",
        "鸡胸": "鸡胸肉", "鸡肉": "鸡胸肉", "虾": "虾仁", "鱼": "三文鱼"
    ]

    /// 中文数字 → 数值。支持 一二两…十百、半、阿拉伯数字。
    static func number(_ text: String) -> Double? {
        if text.isEmpty { return nil }
        if let v = Double(text) { return v }
        if text == "半" { return 0.5 }
        var section = 0.0, digit = 0.0
        for ch in text {
            if let d = cnDigit[ch] { digit = Double(d) }
            else if ch == "十" { section += (digit == 0 ? 1 : digit) * 10; digit = 0 }
            else if ch == "百" { section += (digit == 0 ? 1 : digit) * 100; digit = 0 }
            else { return nil }
        }
        return section + digit
    }

    /// 单位换算。同义单位（个/枚、g/克）也给出提示，绝不静默换算。
    static func convert(qty: Double, from: String, to: String) -> ConsumeConversion {
        let a = unitAlias[from.lowercased()] ?? from
        let b = unitAlias[to.lowercased()] ?? to
        if b.isEmpty {
            return .failed("库存单位为空，请先在食材卡片里补全单位")
        }
        if a.isEmpty {
            return ConsumeConversion(ok: true, value: qty, note: "未写单位，按库存单位「\(to)」计")
        }
        if a == b {
            let note = (!from.isEmpty && !to.isEmpty && from != to)
                ? "按 1\(from)≈1\(to) 计，请核对" : ""
            return ConsumeConversion(ok: true, value: qty, note: note)
        }
        if let wa = weight[a], let wb = weight[b] {
            let rate = wa / wb
            return ConsumeConversion(ok: true, value: (qty * rate * 100).rounded() / 100,
                                     note: "已换算：1\(from) = \(Self.fmt(rate))\(to)")
        }
        if let va = volume[a], let vb = volume[b] {
            let rate = va / vb
            return ConsumeConversion(ok: true, value: (qty * rate * 100).rounded() / 100,
                                     note: "已换算：1\(from) = \(Self.fmt(rate))\(to)")
        }
        return .failed("「\(from)」和库存单位「\(to)」不能直接换算，请修改数量或单位")
    }

    /// 一段文本解析。支持「三个鸡蛋」「200克鸡胸肉」「鸡蛋3个」「鸡蛋」。
    static func parse(_ rawText: String) -> ConsumeSegment? {
        let text = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
            .components(separatedBy: .whitespacesAndNewlines).joined()
        guard !text.isEmpty else { return nil }

        var name = text, num = "1", unit = "", partial = false
        if let (n, u, nm) = matchPrefix(text) {
            num = n; unit = u; name = nm
        } else if let (nm, n, u) = matchSuffix(text) {
            name = nm; num = n; unit = u
        } else {
            partial = true
        }
        guard let qty = number(num), qty > 0, !name.isEmpty else { return nil }
        return ConsumeSegment(raw: text, name: name, qty: qty, unit: unit, isPartial: partial)
    }

    /// 全文本按逗号/顿号/分号/换行拆成多段。
    static func parseAll(_ text: String) -> [ConsumeSegment] {
        let parts = text.components(separatedBy: CharacterSet(charactersIn: ",，、;；\n"))
        return parts.compactMap { parse($0) }
    }

    /// 数值格式化：整数不带 .0，小数保留
    private static func fmt(_ v: Double) -> String {
        v.rounded() == v ? String(Int(v)) : String(v)
    }

    /// 名称归一化（同义词），用于匹配库存。
    static func canonicalName(_ name: String) -> String {
        let key = name.filter { !"的了呀啊吧".contains($0) }
        return aliasName[key] ?? key
    }

    // MARK: - 内部：数量+单位+名称 / 名称+数量+单位 的拆分

    private static let numPattern = "[0-9]+(?:\\.[0-9]+)?|[零〇一二两三四五六七八九十百半]+"
    private static let unitPattern = "毫升|千克|公斤|[A-Za-z]+|[个枚只颗根条头把张片盒袋瓶罐杯块支克斤两升]"

    private static func matchPrefix(_ text: String) -> (String, String, String)? {
        let pattern = "^(\(numPattern))(?:(\(unitPattern)))?(.+)$"
        guard let m = regexMatch(text, pattern), m.count == 4 else { return nil }
        return (m[1], m[2], m[3])
    }

    private static func matchSuffix(_ text: String) -> (String, String, String)? {
        let pattern = "^(.+?)(\(numPattern))(?:(\(unitPattern)))?$"
        guard let m = regexMatch(text, pattern), m.count == 4 else { return nil }
        return (m[1], m[2], m[3])
    }

    private static func regexMatch(_ text: String, _ pattern: String) -> [String]? {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
        let range = NSRange(text.startIndex..., in: text)
        guard let match = regex.firstMatch(in: text, range: range) else { return nil }
        var result: [String] = []
        for i in 0..<match.numberOfRanges {
            guard let r = Range(match.range(at: i), in: text) else { result.append(""); continue }
            result.append(String(text[r]))
        }
        return result
    }
}
