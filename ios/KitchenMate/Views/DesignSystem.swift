import SwiftUI

// MARK: - 设计令牌

enum Theme {
    static let accent = Color(hex: "DD6238")
    static let accentDark = Color(hex: "B94E29")
    static let accentSoft = Color(hex: "FCEDE6")
    static let cold = Color(hex: "3D7EA6")
    static let coldSoft = Color(hex: "E8F1F7")
    static let ink = Color(hex: "1F1B16")
    static let ink2 = Color(hex: "57504A")
    static let muted = Color(hex: "948B81")
    static let line = Color(hex: "E4DED3")
    static let bg = Color(hex: "F4F1EB")
    static let surface = Color.white
    static let success = Color(hex: "5B8C5A")
    static let warning = Color(hex: "D2913A")
    static let danger = Color(hex: "C0574C")

    // 派生色
    static let bgSecondary = Color(hex: "EAE5DC")
    static let inkSecondary = Color(hex: "57504A")
    static let successSoft = Color(hex: "E6F1E6")
    static let dangerSoft = Color(hex: "FBE8E5")
    static let warningSoft = Color(hex: "FCF0DF")

    /// 轻投影
    static let shadowSoft = Color.black.opacity(0.05)

    /// 按名称稳定映射一个徽标色（用于无分类信息的条目）
    static func chipColor(for name: String) -> Color {
        let palette = ["5B8C5A", "C0574C", "3E8E9C", "D9A33F", "C9713F", "A8894E", "8A6BA8", "7C8A93"]
        let hash = name.unicodeScalars.reduce(0) { ($0 &* 31 &+ Int($1.value)) % palette.count }
        return Color(hex: palette[hash])
    }
}

// MARK: - 按钮样式

/// 主操作按钮
struct PrimaryButtonStyle: ButtonStyle {
    var tint: Color = Theme.accent

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(.white)
            .padding(.vertical, 12)
            .padding(.horizontal, 18)
            .background(tint)
            .clipShape(Capsule())
            .opacity(configuration.isPressed ? 0.82 : 1)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.16), value: configuration.isPressed)
    }
}

/// 次级操作按钮
struct SecondaryButtonStyle: ButtonStyle {
    var tint: Color = Theme.ink

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(tint)
            .padding(.vertical, 12)
            .padding(.horizontal, 18)
            .background(Theme.surface)
            .overlay(
                Capsule().stroke(Theme.line, lineWidth: 1)
            )
            .opacity(configuration.isPressed ? 0.75 : 1)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.16), value: configuration.isPressed)
    }
}

extension Color {
    init(hex: String) {
        let scanner = Scanner(string: hex)
        var value: UInt64 = 0
        scanner.scanHexInt64(&value)
        let r = Double((value >> 16) & 0xFF) / 255
        let g = Double((value >> 8) & 0xFF) / 255
        let b = Double(value & 0xFF) / 255
        self.init(.sRGB, red: r, green: g, blue: b, opacity: 1)
    }
}

// MARK: - 食材单字徽标

/// 食材卡片上的中文首字徽标，用分类色区分。
/// 真机可替换为用户拍摄的照片缩略图。
struct FoodBadge: View {
    let text: String
    let color: Color
    var size: CGFloat = 30

    var body: some View {
        Text(text.prefix(1))
            .font(.system(size: size * 0.45, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(
                RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
                    .fill(color)
            )
            .accessibilityLabel(text)
    }
}

// MARK: - 匹配度徽标

struct MatchBadge: View {
    let percentage: Int
    let isReady: Bool

    private var color: Color {
        if isReady { return Theme.success }
        if percentage >= 65 { return Theme.warning }
        return Theme.muted
    }

    var body: some View {
        VStack(alignment: .trailing, spacing: 1) {
            HStack(alignment: .firstTextBaseline, spacing: 0) {
                Text("\(percentage)")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(color)
                Text("%")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(color.opacity(0.7))
            }
            Text(isReady ? "可做" : "匹配度")
                .font(.system(size: 10))
                .foregroundStyle(Theme.muted)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("匹配度 \(percentage)%\(isReady ? "，现在就能做" : "")")
    }
}

// MARK: - 匹配进度条

struct MatchBar: View {
    let percentage: Int
    let isReady: Bool

    private var color: Color {
        if isReady { return Theme.success }
        if percentage >= 65 { return Theme.warning }
        return Color(hex: "7C8A93")
    }

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.line.opacity(0.6))
                Capsule()
                    .fill(color)
                    .frame(width: geo.size.width * CGFloat(percentage) / 100)
            }
        }
        .frame(height: 4)
        .animation(.spring(response: 0.5, dampingFraction: 0.8), value: percentage)
    }
}

// MARK: - 通用卡片容器

struct CardModifier: ViewModifier {
    var padding: CGFloat = 14

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Theme.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(Color(hex: "EFEAE1"), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.03), radius: 3, x: 0, y: 1)
    }
}

extension View {
    func card(padding: CGFloat = 14) -> some View {
        modifier(CardModifier(padding: padding))
    }
}

// MARK: - 提示条

struct HintBanner: View {
    let icon: String
    let text: String
    var tint: Color = Theme.cold
    var background: Color = Theme.coldSoft

    var body: some View {
        HStack(alignment: .top, spacing: 9) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(tint)
            Text(text)
                .font(.system(size: 12))
                .foregroundStyle(tint)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(background)
        )
    }
}

// MARK: - 分类分段控件

struct SegmentBar<Item: Hashable & Identifiable>: View {
    let items: [Item]
    let title: (Item) -> String
    let badge: ((Item) -> Int?)?
    @Binding var selection: Item

    var body: some View {
        HStack(spacing: 2) {
            ForEach(items) { item in
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                        selection = item
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(title(item))
                        if let badge, let count = badge(item), count > 0 {
                            Text("\(count)")
                                .font(.system(size: 11, weight: .semibold))
                                .opacity(0.65)
                        }
                    }
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(selection == item ? Theme.ink : Theme.muted)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .fill(selection == item ? Theme.surface : .clear)
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(Color(hex: "EAE5DC"))
        )
    }
}

/// 简单流式布局：子视图按宽度自动换行（类似 CSS flex-wrap）。
/// 用于层板内食材胶囊、门格内物品等需要挤在一行的场景。
struct FlowLayout: Layout {
    var spacing: CGFloat = 5

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrangeRows(proposal: proposal, subviews: subviews)
        let width = proposal.width ?? .infinity
        let height = rows.reduce(0) { $0 + ($1.map(\.size.height).max() ?? 0) }
            + spacing * CGFloat(max(0, rows.count - 1))
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let rows = arrangeRows(proposal: proposal, subviews: subviews)
        var y = bounds.minY
        for row in rows {
            var x = bounds.minX
            for item in row {
                item.view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(item.size))
                x += item.size.width + spacing
            }
            y += (row.map(\.size.height).max() ?? 0) + spacing
        }
    }

    private struct RowItem {
        let view: LayoutSubviews.Element
        let size: CGSize
    }

    private func arrangeRows(proposal: ProposedViewSize, subviews: Subviews) -> [[RowItem]] {
        let maxWidth = proposal.width ?? .infinity
        var rows: [[RowItem]] = []
        var current: [RowItem] = []
        var currentWidth: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(ProposedViewSize(width: nil, height: nil))
            if currentWidth + size.width > maxWidth, !current.isEmpty {
                rows.append(current)
                current = []
                currentWidth = 0
            }
            current.append(RowItem(view: subview, size: size))
            currentWidth += size.width + spacing
        }
        if !current.isEmpty { rows.append(current) }
        return rows
    }
}

/// 冰箱门型线条图标：与 Demo 的 8 种 SVG 一一对应。
/// 不用 SF Symbols 的 .fill 版本（会渲染成实心块看不出门型），全部自绘。
struct FridgeStyleIcon: View {
    let style: FridgeStyle

    var body: some View {
        ZStack {
            // 外框：自定义为虚线
            RoundedRectangle(cornerRadius: 3)
                .stroke(style == .custom ? Color.secondary.opacity(0.6) : Color.accentColor,
                        style: StrokeStyle(lineWidth: 1.8, dash: style == .custom ? [3, 2] : []))
                .frame(width: 24, height: 30)
            // 内部门缝/把手
            lines(for: style)
                .stroke(Color.accentColor, lineWidth: 1.8)
                .frame(width: 24, height: 30)
        }
    }

    private func lines(for style: FridgeStyle) -> Path {
        var p = Path()
        switch style {
        case .single:
            // 单门：左侧门轴 + 右侧把手
            p.move(to: CGPoint(x: 7, y: 1)); p.addLine(to: CGPoint(x: 7, y: 29))
            p.move(to: CGPoint(x: 17, y: 13)); p.addLine(to: CGPoint(x: 21, y: 13))
        case .double:
            // 上1门下1门：中间横线
            p.move(to: CGPoint(x: 1, y: 15)); p.addLine(to: CGPoint(x: 23, y: 15))
        case .three:
            // 三门：两条横线
            p.move(to: CGPoint(x: 1, y: 10)); p.addLine(to: CGPoint(x: 23, y: 10))
            p.move(to: CGPoint(x: 1, y: 20)); p.addLine(to: CGPoint(x: 23, y: 20))
        case .sideBySide:
            // 对开门：中间竖线 + 两个把手
            p.move(to: CGPoint(x: 12, y: 1)); p.addLine(to: CGPoint(x: 12, y: 29))
            p.move(to: CGPoint(x: 8, y: 14)); p.addLine(to: CGPoint(x: 9, y: 14))
            p.move(to: CGPoint(x: 15, y: 14)); p.addLine(to: CGPoint(x: 16, y: 14))
        case .four:
            // 十字四门：十字
            p.move(to: CGPoint(x: 12, y: 1)); p.addLine(to: CGPoint(x: 12, y: 29))
            p.move(to: CGPoint(x: 1, y: 15)); p.addLine(to: CGPoint(x: 23, y: 15))
        case .french:
            // 法式：上半对开 + 下方一个大抽屉
            p.move(to: CGPoint(x: 12, y: 1)); p.addLine(to: CGPoint(x: 12, y: 17))
            p.move(to: CGPoint(x: 1, y: 17)); p.addLine(to: CGPoint(x: 23, y: 17))
            p.move(to: CGPoint(x: 1, y: 20)); p.addLine(to: CGPoint(x: 23, y: 20))
        case .japanese:
            // 日式多门：多条横线（多室分层）
            for y in [8, 15, 22] {
                p.move(to: CGPoint(x: 1, y: CGFloat(y)))
                p.addLine(to: CGPoint(x: 23, y: CGFloat(y)))
            }
        case .custom:
            // 自定义：加号
            p.move(to: CGPoint(x: 12, y: 7)); p.addLine(to: CGPoint(x: 12, y: 23))
            p.move(to: CGPoint(x: 4, y: 15)); p.addLine(to: CGPoint(x: 20, y: 15))
        }
        return p
    }
}

/// 图片放大用的可识别包装（fullScreenCover item 需要 Identifiable）
struct IdentifiedImage: Identifiable {
    let id = UUID()
    let image: UIImage
}

/// 全屏图片放大：点任意处关闭
struct ImageZoomView: View {
    let image: UIImage
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .padding(24)
            VStack {
                HStack {
                    Spacer()
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 36, height: 36)
                            .background(Circle().fill(Color.white.opacity(0.16)))
                    }
                    .padding(20)
                }
                Spacer()
                Text("点任意处关闭")
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.6))
                    .padding(.bottom, 30)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { dismiss() }
    }
}
