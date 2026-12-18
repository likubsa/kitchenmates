import SwiftUI

// MARK: - 拍照建模指导页

/// 拍照前的图文指导：告诉用户拍哪些照片、怎么拍、什么角度/光线。
/// 示意图全部用 SwiftUI 绘制，不依赖外部图片资源，离线可用。
struct CameraGuideView: View {
    @Environment(KitchenStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    ForEach(GuideStep.allCases) { step in
                        GuideStepCard(step: step)
                    }
                    tipsCard
                    startButton
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, 28)
            }
            .background(Theme.bg)
            .navigationTitle("拍照建模指引")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { dismiss() }
                }
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Image(systemName: "camera.viewfinder")
                    .font(.system(size: 26))
                    .foregroundStyle(Theme.accent)
                Text("拍 4 组照片，建模更准")
                    .font(.system(size: 18, weight: .bold))
            }
            Text("按下面顺序拍摄，系统会识别隔板和食材；拍不全的层可随后在手动编辑里补齐。")
                .font(.system(size: 13))
                .foregroundStyle(Theme.ink2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Theme.accentSoft)
        )
    }

    private var tipsCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("拍摄要点", systemImage: "lightbulb")
                .font(.system(size: 14, weight: .bold))
            GuideTipRow(text: "打开冰箱门后先 stationary 停 1 秒，等光线稳定再拍。")
            GuideTipRow(text: "手机与隔板保持平行、正对层板，避免斜拍导致分层误判。")
            GuideTipRow(text: "一次只拍一层：把该层食材集中摆开、不要互相遮挡。")
            GuideTipRow(text: "光线不足时开闪光灯或用手电，避免玻璃反光遮住食材。")
            GuideTipRow(text: "门格单独拍：上/中/下门格各来一张特写。")
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Theme.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Theme.line, lineWidth: 1)
        )
    }

    private var startButton: some View {
        Button {
            dismiss()
            store.showingCameraModeling = true
        } label: {
            HStack {
                Image(systemName: "camera.fill")
                Text("开始拍照")
                    .font(.system(size: 16, weight: .semibold))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Capsule().fill(Theme.accent))
            .foregroundStyle(.white)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 指引步骤数据

enum GuideStep: Int, CaseIterable, Identifiable {
    case overall = 0
    case shelves
    case door
    case freezer

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .overall: return "① 冷藏室全景"
        case .shelves: return "② 各层特写"
        case .door: return "③ 门储物格"
        case .freezer: return "④ 冷冻室"
        }
    }

    var subtitle: String {
        switch self {
        case .overall: return "退后半步，把整个冷藏室连同隔板拍全，用于判断有几层。"
        case .shelves: return "由上到下，每层拍一张；食材摊开、正面朝镜头。"
        case .door: return "门打开，上门格、中门格、下门格各拍一张特写。"
        case .freezer: return "冷冻室抽屉拉开，拍内部；有分层就逐层拍。"
        }
    }

    var countText: String {
        switch self {
        case .overall: return "1 张"
        case .shelves: return "2-4 张"
        case .door: return "2-3 张"
        case .freezer: return "1-2 张"
        }
    }
}

// MARK: - 单个步骤卡片（含 SwiftUI 绘制示意图）

struct GuideStepCard: View {
    let step: GuideStep

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(step.title)
                    .font(.system(size: 15, weight: .bold))
                Spacer()
                Text(step.countText)
                    .font(.system(size: 11, weight: .semibold))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Theme.coldSoft))
                    .foregroundStyle(Theme.cold)
            }
            HStack(alignment: .center, spacing: 12) {
                GuideSketch(step: step)
                    .frame(width: 96, height: 108)
                Text(step.subtitle)
                    .font(.system(size: 12.5))
                    .foregroundStyle(Theme.ink2)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
        }
        .padding(13)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Theme.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Theme.line, lineWidth: 1)
        )
    }
}

/// 冰箱拍摄示意图：用形状绘制取景框、隔板、门格与"对准"提示。
struct GuideSketch: View {
    let step: GuideStep

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10)
                .fill(Color(hex: "EEF4F8"))
            RoundedRectangle(cornerRadius: 10)
                .strokeBorder(Color(hex: "B9CFDD"), lineWidth: 1.5)

            switch step {
            case .overall:
                fridgeShape(shelfLines: [0.35, 0.62])
            case .shelves:
                fridgeShape(shelfLines: [0.5], highlightBand: true)
            case .door:
                doorShape
            case .freezer:
                freezerShape
            }

            // 取景框四角
            VStack {
                HStack {
                    CornerMark().frame(width: 14, height: 14)
                    Spacer()
                    CornerMark().frame(width: 14, height: 14).rotationEffect(.degrees(90))
                }
                Spacer()
                HStack {
                    CornerMark().frame(width: 14, height: 14).rotationEffect(.degrees(-90))
                    Spacer()
                    CornerMark().frame(width: 14, height: 14).rotationEffect(.degrees(180))
                }
            }
            .padding(6)
            .foregroundStyle(Theme.accent)
        }
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private func fridgeShape(shelfLines: [CGFloat], highlightBand: Bool = false) -> some View {
        GeometryReader { geo in
            let w = geo.size.width * 0.52
            let h = geo.size.height * 0.76
            ZStack {
                RoundedRectangle(cornerRadius: 5)
                    .fill(Color.white)
                    .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(Color(hex: "7794A8"), lineWidth: 1.5))
                    .frame(width: w, height: h)
                if highlightBand {
                    Rectangle()
                        .fill(Theme.accent.opacity(0.16))
                        .frame(width: w - 6, height: h * 0.34)
                        .offset(y: -h * 0.12)
                }
                ForEach(shelfLines, id: \.self) { r in
                    Rectangle()
                        .fill(Color(hex: "7794A8"))
                        .frame(width: w - 6, height: 2)
                        .offset(y: (r - 0.5) * h)
                }
                // 食材小方块
                ForEach(0..<4, id: \.self) { i in
                    RoundedRectangle(cornerRadius: 2)
                        .fill(i % 2 == 0 ? Color(hex: "9BBF8F") : Color(hex: "E0B06A"))
                        .frame(width: 9, height: 9)
                        .offset(x: CGFloat(i % 2 == 0 ? -1 : 1) * w * 0.18,
                                y: -h * 0.16)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private var doorShape: some View {
        GeometryReader { geo in
            let w = geo.size.width * 0.7
            let h = geo.size.height * 0.66
            VStack(spacing: 4) {
                ForEach(0..<3, id: \.self) { _ in
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Color.white)
                        .overlay(RoundedRectangle(cornerRadius: 3).strokeBorder(Color(hex: "7794A8"), lineWidth: 1))
                        .frame(width: w, height: h / 3 - 3)
                        .overlay(
                            HStack(spacing: 3) {
                                Circle().fill(Color(hex: "9BBF8F")).frame(width: 6, height: 6)
                                Circle().fill(Color(hex: "E0B06A")).frame(width: 6, height: 6)
                            }
                        )
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private var freezerShape: some View {
        GeometryReader { geo in
            let w = geo.size.width * 0.6
            let h = geo.size.height * 0.5
            RoundedRectangle(cornerRadius: 5)
                .fill(Color(hex: "DCEBF4"))
                .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(Color(hex: "7794A8"), lineWidth: 1.5))
                .frame(width: w, height: h)
                .overlay(
                    Image(systemName: "snowflake")
                        .font(.system(size: 18))
                        .foregroundStyle(Theme.cold)
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

/// 取景框角标
struct CornerMark: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: 0, y: rect.height))
        p.addLine(to: CGPoint(x: 0, y: 0))
        p.addLine(to: CGPoint(x: rect.width, y: 0))
        return p
    }
}

// MARK: - 指引要点行

struct GuideTipRow: View {
    let text: String
    var body: some View {
        HStack(alignment: .top, spacing: 7) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 12))
                .foregroundStyle(Theme.success)
            Text(text)
                .font(.system(size: 12))
                .foregroundStyle(Theme.ink2)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
