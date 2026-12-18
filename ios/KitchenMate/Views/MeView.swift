import SwiftUI
import SwiftData
import AVFoundation

// MARK: - 我的

struct MeView: View {
    @Environment(KitchenStore.self) private var store
    @Environment(NetworkMonitor.self) private var network
    @State private var showingResetAlert = false
    @State private var showingCamera = false
    @State private var showingCycleConfig = false

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                profileCard
                reminderPanel
                syncCard
                settingsGroup
                dataGroup
                Text("厨伴 KitchenMate · iOS 原型 v0.1\n数据保存在本机 SwiftData，离线可用")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.muted)
                    .multilineTextAlignment(.center)
                    .padding(.top, 6)
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 24)
        }
        .background(Theme.bg)
        .navigationTitle("我的")
        .sheet(isPresented: $showingCycleConfig) {
            CycleConfigSheet()
        }
        .sheet(item: $store.showingCheckin) { kind in
            CheckinView(kind: kind)
        }
    }

    // MARK: 周期盘点提醒面板

    private var reminderPanel: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    Label("周期盘点提醒", systemImage: "bell")
                        .font(.system(size: 14, weight: .bold))
                    Text("按 \(store.household.memberCount) 人 · \(store.household.cookFrequency.displayName) 自动推算周期")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.muted)
                }
                Spacer()
                Button {
                    showingCycleConfig = true
                } label: {
                    Label("调整", systemImage: "slider.horizontal.3")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(Theme.ink2)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(Theme.surface))
                        .overlay(Capsule().stroke(Theme.line, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }

            VStack(spacing: 0) {
                ForEach(Array(store.reminders.enumerated()), id: \.element.id) { idx, reminder in
                    ReminderRow(reminder: reminder)
                    if idx < store.reminders.count - 1 {
                        Divider().background(Color(hex: "EFEAE1"))
                    }
                }
            }
        }
        .card()
    }

    private var profileCard: some View {
        HStack(spacing: 13) {
            Text("厨")
                .font(.system(size: 19, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 50, height: 50)
                .background(Circle().fill(LinearGradient(colors: [Color(hex: "F0A068"), Color(hex: "D5643A")],
                                                           startPoint: .top, endPoint: .bottom)))
            VStack(alignment: .leading, spacing: 3) {
                Text("主厨")
                    .font(.system(size: 16, weight: .bold))
                Text("已管理 \(store.foodItems.count) 件食材 · \(store.recipes.count) 道菜谱")
                    .font(.system(size: 11.5))
                    .foregroundStyle(Theme.muted)
            }
            Spacer()
        }
        .card()
    }

    private var syncCard: some View {
        let pending = store.sync.pendingCount
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("数据同步")
                    .font(.system(size: 13, weight: .semibold))
                Spacer()
                Text(statusText(pending))
                    .font(.system(size: 10.5, weight: .bold))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(statusColor(pending)))
                    .foregroundStyle(statusColor(pending))
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 7) {
                    Text("状态").frame(width: 52, alignment: .leading)
                    Text(network.isOnline ? "在线 · 变更实时写入云端" : "离线 · 变更暂存本地")
                }
                .font(.system(size: 11.5))
                .foregroundStyle(Theme.ink2)

                if let last = store.sync.lastSyncedAt {
                    HStack(spacing: 7) {
                        Text("上次同步").frame(width: 52, alignment: .leading)
                        Text(last.formatted(date: .omitted, time: .shortened))
                    }
                    .font(.system(size: 11.5))
                    .foregroundStyle(Theme.ink2)
                }
            }

            if pending > 0 && network.isOnline {
                Button {
                    Task { await store.sync.replay() }
                } label: {
                    Label("立即同步", systemImage: "arrow.triangle.2.circlepath")
                        .font(.system(size: 12, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Theme.accent))
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
            }
        }
        .card()
    }

    private func statusText(_ pending: Int) -> String {
        if !network.isOnline { return "离线模式" }
        return pending > 0 ? "\(pending) 项待同步" : "已同步"
    }

    private func statusColor(_ pending: Int) -> Color {
        if !network.isOnline { return Color(hex: "9A6A22") }
        return pending > 0 ? Color(hex: "9A6A22") : Color(hex: "40704A")
    }

    private var settingsGroup: some View {
        VStack(spacing: 0) {
            SettingRow(icon: "wifi", title: "联网使用", value: network.isOnline ? "已开启" : "已关闭") {
                network.toggleSimulation()
            }
            Divider().padding(.leading, 46)
            SettingRow(icon: "sparkles", title: "智能推荐", value: "本地规则 + 云端精选") {}
            Divider().padding(.leading, 46)
            SettingRow(icon: "refrigerator", title: "冰箱空间管理",
                       value: "\(store.compartments.count) 个空间") {}
            Divider().padding(.leading, 46)
            SettingRow(icon: "book", title: "我的自定义菜谱",
                       value: "\(store.recipes.filter { $0.isCustom }.count) 道") {}
        }
        .card(padding: 0)
    }

    private var dataGroup: some View {
        VStack(spacing: 0) {
            SettingRow(icon: "square.and.arrow.up", title: "导出数据", value: "JSON") {
                exportData()
            }
            Divider().padding(.leading, 46)
            SettingRow(icon: "trash", title: "清空并重置", value: "") {
                showingResetAlert = true
            }
        }
        .card(padding: 0)
        .alert("确认清空所有本地数据？", isPresented: $showingResetAlert) {
            Button("取消", role: .cancel) {}
            Button("清空", role: .destructive) { resetAll() }
        }
    }

    private func exportData() {
        let payload: [String: Any] = [
            "items": store.foodItems.map { ["name": $0.name, "qty": $0.quantity, "days": $0.remainingDays] },
            "kitchen": store.kitchenItems.map { ["name": $0.name, "kind": $0.kind.rawValue, "owned": $0.isOwned] },
            "recipes": store.recipes.map { ["name": $0.name, "category": $0.category.rawValue] }
        ]
        guard let data = try? JSONSerialization.data(withJSONObject: payload, options: .prettyPrinted) else { return }
        let tmp = FileManager.default.temporaryDirectory.appendingPathComponent("kitchenmate-export.json")
        try? data.write(to: tmp)
        let activity = UIActivityViewController(activityItems: [tmp], applicationActivities: nil)
        // iPad 需要 popover 锚点
        if let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let root = scene.keyWindow?.rootViewController {
            activity.popoverPresentationController?.sourceView = root.view
            activity.popoverPresentationController?.sourceRect = CGRect(x: root.view.bounds.midX,
                                                                      y: root.view.bounds.midY, width: 0, height: 0)
            root.present(activity, animated: true)
        }
    }

    private func resetAll() {
        for item in store.foodItems { store.delete(item: item) }
        for kit in store.kitchenItems { store.delete(kitchenItem: kit) }
    }
}

// MARK: - 设置行

struct SettingRow: View {
    let icon: String
    let title: String
    let value: String
    let action: () -> Void

    var body: some View {
        HStack(spacing: 11) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Theme.ink2)
                .frame(width: 29, height: 29)
                .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color(hex: "EAE5DC")))
            Text(title)
                .font(.system(size: 13.5))
                .foregroundStyle(Theme.ink)
            Spacer()
            if !value.isEmpty {
                Text(value)
                    .font(.system(size: 12.5))
                    .foregroundStyle(Theme.muted)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .contentShape(Rectangle())
        .onTapGesture(perform: action)
    }
}

// MARK: - 拍照识别界面

struct CameraCaptureView: View {
    @Environment(KitchenStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var session = AVCaptureSession()
    @State private var photoOutput = AVCapturePhotoOutput()
    @State private var isProcessing = false
    @State private var results: [RecognitionResult] = []
    @State private var showingResults = false
    @State private var errorMessage: String?

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            CameraPreview(session: session)
                .ignoresSafeArea()

            VStack {
                HStack {
                    Button {
                        session.stopRunning()
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(10)
                            .background(Circle().fill(.black.opacity(0.45)))
                    }
                    Spacer()
                    Text("识别冰箱结构")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                    Spacer()
                    Color.clear.frame(width: 34, height: 34)
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)

                Spacer()

                if isProcessing {
                    VStack(spacing: 10) {
                        ProgressView().tint(.white)
                        Text("正在识别空间结构…")
                            .font(.system(size: 13))
                            .foregroundStyle(.white.opacity(0.9))
                    }
                } else {
                    VStack(spacing: 12) {
                        Text("将摄像头对准冰箱内部，识别分层结构")
                            .font(.system(size: 12.5))
                            .foregroundStyle(.white.opacity(0.8))
                        Button {
                            capture()
                        } label: {
                            Circle()
                                .strokeBorder(.white, lineWidth: 4)
                                .background(Circle().fill(.white))
                                .frame(width: 68, height: 68)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.bottom, 34)
                }
            }
        }
        .onAppear { configureSession() }
        .onDisappear { session.stopRunning() }
        .sheet(isPresented: $showingResults) {
            RecognitionResultSheet(results: results)
        }
        .alert("识别失败", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("好") { dismiss() }
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private func configureSession() {
        guard !session.isRunning else { return }
        session.beginConfiguration()
        session.sessionPreset = .photo

        // 优先使用广角后置摄像头（贴近冰箱拍摄）
        let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back)
        guard let device,
              let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input) else {
            session.commitConfiguration()
            errorMessage = "无法访问摄像头，请检查相机权限"
            return
        }
        session.addInput(input)

        if session.canAddOutput(photoOutput) {
            session.addOutput(photoOutput)
        }
        session.commitConfiguration()
        session.startRunning()
    }

    private func capture() {
        let settings = AVCapturePhotoSettings()
        settings.flashMode = .off
        photoOutput.capturePhoto(with: settings, delegate: self)
        isProcessing = true
    }
}

// MARK: - 拍照委托

extension CameraCaptureView: AVCapturePhotoCaptureDelegate {
    nonisolated func photoOutput(_ output: AVCapturePhotoOutput,
                                 didFinishProcessingPhoto photo: AVCapturePhoto,
                                 error: Error?) {
        guard error == nil,
              let data = photo.fileDataRepresentation(),
              let image = UIImage(data: data),
              let cgImage = image.cgImage else {
            Task { @MainActor in
                isProcessing = false
                errorMessage = "照片拍摄失败"
            }
            return
        }

        Task { @MainActor in
            let recognized = await store.recognition.recognize(image: cgImage)
            isProcessing = false
            if recognized.isEmpty {
                errorMessage = "未能识别出冰箱结构，可改用手动创建"
            } else {
                results = recognized
                showingResults = true
            }
        }
    }
}

// MARK: - 相机预览

struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.videoPreviewLayer.session = session
        view.videoPreviewLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ uiView: PreviewView, context: Context) {
        uiView.videoPreviewLayer.session = session
    }

    final class PreviewView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var videoPreviewLayer: AVCaptureVideoPreviewLayer {
            layer as! AVCaptureVideoPreviewLayer
        }
    }
}

// MARK: - 识别结果确认

struct RecognitionResultSheet: View {
    @Environment(KitchenStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let results: [RecognitionResult]
    @State private var selected: Set<Int> = []

    var body: some View {
        NavigationStack {
            List {
                Section("空间结构") {
                    ForEach(results.filter { isCompartment($0) }) { result in
                        if case .compartment(let name, let type) = result.kind {
                            HStack {
                                FoodBadge(text: name, color: type == .freezer ? Theme.cold : Theme.success, size: 30)
                                VStack(alignment: .leading) {
                                    Text(name).font(.system(size: 14, weight: .semibold))
                                    Text(type.displayName)
                                        .font(.system(size: 11))
                                        .foregroundStyle(Theme.muted)
                                }
                                Spacer()
                                Text("\(Int(result.confidence * 100))%")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(Theme.success)
                            }
                        }
                    }
                }

                Section("识别到的食材") {
                    ForEach(Array(results.enumerated()), id: \.element.id) { index, result in
                        if case .food(let name, let category) = result.kind {
                            Button {
                                if selected.contains(index) { selected.remove(index) }
                                else { selected.insert(index) }
                            } label: {
                                HStack {
                                    Image(systemName: selected.contains(index) ? "checkmark.circle.fill" : "circle")
                                        .foregroundStyle(selected.contains(index) ? Theme.success : Theme.line)
                                    FoodBadge(text: name, color: Color(hex: category.hexColor), size: 28)
                                    Text(name).font(.system(size: 14))
                                    Spacer()
                                    Text("\(Int(result.confidence * 100))%")
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundStyle(Theme.success)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .navigationTitle("识别结果")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("确认入库") {
                        confirmImport()
                    }
                }
            }
            .onAppear {
                selected = Set(results.indices.filter { !isCompartment(results[$0]) })
            }
        }
    }

    private func isCompartment(_ result: RecognitionResult) -> Bool {
        if case .compartment = result.kind { return true }
        return false
    }

    private func confirmImport() {
        let foodResults = results.enumerated().filter { selected.contains($0.offset) }
        // 简单映射：按识别顺序落到冷藏区下层与中层
        let shelves = store.compartments.flatMap { $0.shelves.sorted { $0.sortOrder < $1.sortOrder } }
        for (i, entry) in foodResults.enumerated() {
            guard case .food(let name, let category) = entry.element.kind else { continue }
            let shelf = shelves[min(i + 1, max(shelves.count - 1, 0))]
            store.addItem(name: name,
                          category: category,
                          quantity: 1,
                          unit: "份",
                          remainingDays: 7,
                          to: shelf,
                          source: .camera)
        }
        dismiss()
    }
}

// MARK: - 提醒行

/// 单类物品的盘点提醒行：显示上次更新时间、下次提醒时间，
/// 并提供「确认无更新」（快速推进周期）与「去盘点」两个动作。
struct ReminderRow: View {
    @Environment(KitchenStore.self) private var store
    let reminder: InventoryReminder

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(badgeColor)
                Text(reminder.kind.shortName)
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(.white)
            }
            .frame(width: 30, height: 30)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(reminder.kind.displayName)
                        .font(.system(size: 13, weight: .semibold))
                    Text(reminder.status.displayText)
                        .font(.system(size: 10, weight: .bold))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(badgeColor.opacity(0.14)))
                        .foregroundStyle(badgeColor)
                }
                Text("上次更新 \(Self.dateFormatter.string(from: reminder.lastCheckedAt))"
                     + "（\(Self.relFormatter.localizedString(for: reminder.lastCheckedAt, relativeTo: Date()))）"
                     + " · 每 \(reminder.cycleDays) 天盘点一次")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.muted)
                    .lineLimit(2)
                Text("下次提醒 \(Self.dateFormatter.string(from: reminder.nextDueAt)) · \(reminder.daysLeftText)")
                    .font(.system(size: 11))
                    .foregroundStyle(reminder.needsAttention ? Theme.accent : Theme.ink2)
            }

            Spacer(minLength: 0)

            VStack(spacing: 5) {
                Button {
                    store.confirmNoChange(kind: reminder.kind)
                } label: {
                    Text("确认无更新")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(Theme.ink))
                }
                .buttonStyle(.plain)

                Button {
                    store.showingCheckin = reminder.kind
                } label: {
                    Text("去盘点")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Theme.ink2)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(Theme.surface))
                        .overlay(Capsule().stroke(Theme.line, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 11)
    }

    private var badgeColor: Color {
        switch reminder.status {
        case .overdue: return Theme.danger
        case .today, .soon: return Theme.warning
        case .ok: return Theme.success
        }
    }

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    private static let relFormatter: RelativeDateTimeFormatter = {
        let f = RelativeDateTimeFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.unitsStyle = .short
        return f
    }()
}

// MARK: - 周期配置

/// 盘点周期设置：人数 × 做饭频率 → 各类物品的盘点周期。
struct CycleConfigSheet: View {
    @Environment(KitchenStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    memberPicker
                    frequencyPicker
                    previewCard
                    HintBanner(
                        icon: "flame",
                        text: "公式：基准 7 天 × 人数系数 × 频率系数。基准对应「1 人 / 每周 3 次」；冰箱食材消耗最快故周期最短，厨具几乎不变故周期最长（上限 180 天）。"
                    )
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 24)
            }
            .background(Theme.bg)
            .navigationTitle("盘点周期设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }

    // MARK: 人数

    private var memberPicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("家庭人数")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Theme.ink2)

            HStack(spacing: 7) {
                ForEach(1...6, id: \.self) { n in
                    Button {
                        store.updateHousehold(memberCount: n, frequency: store.household.cookFrequency)
                    } label: {
                        Text("\(n)")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(store.household.memberCount == n ? .white : Theme.ink2)
                            .frame(maxWidth: .infinity)
                            .frame(height: 44)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(store.household.memberCount == n ? Theme.ink : Theme.surface)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .strokeBorder(Theme.line, lineWidth: store.household.memberCount == n ? 0 : 1)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }

            Text("人越多消耗越快，盘点周期相应缩短（当前系数 \\(String(format: "%.2f", store.household.sizeFactor()))）")
                .font(.system(size: 11))
                .foregroundStyle(Theme.muted)
        }
    }

    // MARK: 频率

    private var frequencyPicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("做饭频率")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Theme.ink2)

            VStack(spacing: 5) {
                ForEach(CookFrequency.allCases) { f in
                    Button {
                        store.updateHousehold(memberCount: store.household.memberCount, frequency: f)
                    } label: {
                        HStack(spacing: 9) {
                            Text(f.displayName)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Theme.ink)
                            Text(f.perWeekText)
                                .font(.system(size: 10.5))
                                .foregroundStyle(Theme.muted)
                            Spacer()
                            Text("×\\(String(format: "%.2f", f.factor))")
                                .font(.system(size: 10.5, weight: .bold))
                                .foregroundStyle(store.household.cookFrequency == f ? Theme.accentDark : Theme.muted)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(store.household.cookFrequency == f ? Theme.accentSoft : Theme.surface)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(store.household.cookFrequency == f ? Theme.accent : Theme.line, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: 推算预览

    private var previewCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("推算结果")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(Theme.ink2)

            VStack(spacing: 5) {
                ForEach(store.reminders) { r in
                    HStack {
                        Text(r.kind.displayName)
                            .font(.system(size: 12.5))
                        Spacer()
                        Text("每 \(r.cycleDays) 天")
                            .font(.system(size: 12.5, weight: .bold))
                        Text(r.daysLeftText)
                            .font(.system(size: 11))
                            .foregroundStyle(r.needsAttention ? Theme.danger : Theme.muted)
                            .frame(width: 66, alignment: .trailing)
                    }
                }
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color(hex: "FBF9F6"))
            )
        }
    }
}
