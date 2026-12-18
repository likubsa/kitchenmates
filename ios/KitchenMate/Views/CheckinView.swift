import SwiftUI
import PhotosUI

// MARK: - 周期盘点页

/// 逐项核对冰箱食材 / 厨具 / 调味品 / 常备食材。
///
/// 两种确认路径：
/// - 「全部还在」→ 快速确认无更新，只推进盘点时间
/// - 「保存盘点结果」→ 逐项划掉已用完的，其余保留
struct CheckinView: View {
    @Environment(KitchenStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let kind: InventoryKind

    /// 被用户划掉（已经用完）的条目
    @State private var removed: Set<UUID> = []
    /// 盘点项的分栏
    @State private var activeKind: InventoryKind = .fridge
    @State private var didLoad = false

    private var entries: [CheckinEntry] {
        store.checkinEntries(for: activeKind)
    }

    private var reminder: InventoryReminder? {
        store.reminders.first { $0.kind == activeKind }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    if let r = reminder {
                        metaCard(r)
                    }

                    kindPicker

                    VStack(spacing: 8) {
                        ForEach(entries) { entry in
                            CheckinRow(
                                entry: entry,
                                isRemoved: removed.contains(entry.id),
                                image: imageFor(entry),
                                onToggle: { toggle(entry.id) }
                            )
                        }
                    }

                    if entries.isEmpty {
                        Text("该分类暂无条目")
                            .font(.system(size: 13))
                            .foregroundStyle(Theme.muted)
                            .padding(.vertical, 30)
                    }

                    HintBanner(
                        icon: "hand.draw",
                        text: "点击左侧圆圈把「已经用完 / 不在了」的物品划掉。保存时只有划掉的会被删除，其余保留。"
                    )
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 24)
            }
            .background(Theme.bg)
            .navigationTitle("盘点\(activeKind.displayName)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { dismiss() }
                }
            }
            .safeAreaInset(edge: .bottom) {
                footer
            }
        }
        .onAppear {
            guard !didLoad else { return }
            didLoad = true
            activeKind = kind
        }
    }

    // MARK: 顶部元信息

    private func metaCard(_ r: InventoryReminder) -> some View {
        HStack(spacing: 10) {
            metaCell(title: "上次更新",
                     value: Self.dateFormatter.string(from: r.lastCheckedAt),
                     note: Self.relFormatter.localizedString(for: r.lastCheckedAt, relativeTo: Date()))
            metaCell(title: "下次提醒",
                     value: Self.dateFormatter.string(from: r.nextDueAt),
                     note: r.daysLeftText,
                     highlight: r.needsAttention)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(Theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .shadow(color: Theme.shadowSoft, radius: 6, y: 2)
    }

    private func metaCell(title: String, value: String, note: String, highlight: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 11))
                .foregroundStyle(Theme.muted)
            Text(value)
                .font(.system(size: 15, weight: .bold))
            Text(note)
                .font(.system(size: 11))
                .foregroundStyle(highlight ? Theme.accent : Theme.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: 分栏

    private var kindPicker: some View {
        HStack(spacing: 6) {
            ForEach(InventoryKind.allCases) { k in
                Button {
                    activeKind = k
                    removed.removeAll()
                } label: {
                    VStack(spacing: 2) {
                        Text(k.displayName)
                            .font(.system(size: 12, weight: .semibold))
                        Text(k.shortName)
                            .font(.system(size: 9.5))
                            .opacity(0.7)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 7)
                    .background(activeKind == k ? Theme.ink : Color.clear)
                    .foregroundStyle(activeKind == k ? .white : Theme.inkSecondary)
                    .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(Theme.bgSecondary)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    // MARK: 底部按钮

    private var footer: some View {
        VStack(spacing: 9) {
            Button {
                store.confirmNoChange(kind: activeKind)
                dismiss()
            } label: {
                Label("全部还在", systemImage: "checkmark")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(SecondaryButtonStyle())

            Button {
                store.completeCheckin(kind: activeKind, removedItemIDs: removed)
                dismiss()
            } label: {
                Label("保存盘点结果", systemImage: "square.and.arrow.down")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(PrimaryButtonStyle())
        }
        .padding(.horizontal, 18)
        .padding(.top, 11)
        .padding(.bottom, 10)
        .background(.ultraThinMaterial)
    }

    // MARK: 辅助

    private func toggle(_ id: UUID) {
        if removed.contains(id) {
            removed.remove(id)
        } else {
            removed.insert(id)
        }
    }

    private func imageFor(_ entry: CheckinEntry) -> UIImage? {
        guard let path = entry.imagePath else { return nil }
        return ImageStore.shared.loadImage(named: path)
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

// MARK: - 盘点行

struct CheckinRow: View {
    let entry: CheckinEntry
    let isRemoved: Bool
    let image: UIImage?
    let onToggle: () -> Void

    var body: some View {
        HStack(spacing: 11) {
            Button(action: onToggle) {
                Image(systemName: isRemoved ? "circle" : "checkmark.circle.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(isRemoved ? Theme.line : Theme.accent)
            }
            .buttonStyle(.plain)

            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 30, height: 30)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            } else {
                Text(String(entry.name.prefix(1)))
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 30, height: 30)
                    .background(Theme.chipColor(for: entry.name))
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(entry.name)
                    .font(.system(size: 14, weight: .semibold))
                    .strikethrough(isRemoved)
                    .foregroundStyle(isRemoved ? Theme.muted : Theme.ink)
                HStack(spacing: 4) {
                    Text(entry.location)
                    if let w = entry.warning {
                        Text("· \(w)")
                            .foregroundStyle(Theme.danger)
                    }
                }
                .font(.system(size: 11))
                .foregroundStyle(Theme.muted)
            }

            Spacer(minLength: 0)

            Text(isRemoved ? "没了" : "在")
                .font(.system(size: 11, weight: .semibold))
                .padding(.horizontal, 9)
                .padding(.vertical, 3)
                .background(isRemoved ? Theme.dangerSoft : Theme.successSoft)
                .foregroundStyle(isRemoved ? Theme.danger : Theme.success)
                .clipShape(Capsule())
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Theme.surface)
        .opacity(isRemoved ? 0.55 : 1)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .shadow(color: Theme.shadowSoft, radius: 4, y: 1)
        .contentShape(Rectangle())
        .onTapGesture(perform: onToggle)
    }
}

// MARK: - 厨具图片选择器

/// 厨具实物图片的选择与预览。
///
/// 支持相机（UIImagePickerController）与相册（PhotosPicker）两条路径，
/// 选中后立即压缩并写入本地。
struct KitchenImagePickerView: View {
    @Environment(KitchenStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let item: KitchenItem

    @State private var photoItem: PhotosPickerItem?
    @State private var showingCamera = false
    @State private var isWorking = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    preview

                    VStack(spacing: 9) {
                        Button {
                            showingCamera = true
                        } label: {
                            Label("拍照", systemImage: "camera")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(SecondaryButtonStyle())

                        PhotosPicker(selection: $photoItem, matching: .images) {
                            Label("从相册选择", systemImage: "photo")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(SecondaryButtonStyle())

                        if item.hasImage {
                            Button(role: .destructive) {
                                store.clearImage(for: item)
                                dismiss()
                            } label: {
                                Label("移除图片", systemImage: "trash")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(SecondaryButtonStyle())
                        }
                    }

                    if let err = errorMessage {
                        Text(err)
                            .font(.system(size: 12))
                            .foregroundStyle(Theme.danger)
                    }

                    HintBanner(
                        icon: "info.circle",
                        text: "图片会压缩到长边 320px 的 JPEG 写入本地，离线也能显示；联网后自动同步到云端图库。"
                    )
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 24)
            }
            .background(Theme.bg)
            .navigationTitle(item.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { dismiss() }
                }
            }
        }
        .sheet(isPresented: $showingCamera) {
            CameraPicker { image in
                apply(image)
            }
            .ignoresSafeArea()
        }
        .onChange(of: photoItem) { _, newValue in
            guard let newValue else { return }
            Task {
                isWorking = true
                defer { isWorking = false }
                if let data = try? await newValue.loadTransferable(type: Data.self),
                   let ui = UIImage(data: data) {
                    apply(ui)
                } else {
                    errorMessage = "图片读取失败，请换一张试试"
                }
            }
        }
        .overlay {
            if isWorking {
                ProgressView().controlSize(.large)
            }
        }
    }

    private var preview: some View {
        Group {
            if let img = store.image(for: item) {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 240)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            } else {
                VStack(spacing: 9) {
                    Image(systemName: "photo")
                        .font(.system(size: 30, weight: .light))
                        .foregroundStyle(Theme.muted)
                    Text("暂无实物图片")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.muted)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 170)
                .background(Theme.bgSecondary)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
        }
        .padding(.top, 6)
    }

    private func apply(_ image: UIImage) {
        if store.setImage(image, for: item) {
            dismiss()
        } else {
            errorMessage = "保存失败，请重试"
        }
    }
}

// MARK: - 相机取图（UIImagePickerController 包装）

struct CameraPicker: UIViewControllerRepresentable {
    let onCapture: (UIImage) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onCapture: onCapture)
    }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = UIImagePickerController.isSourceTypeAvailable(.camera) ? .camera : .photoLibrary
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let onCapture: (UIImage) -> Void

        init(onCapture: @escaping (UIImage) -> Void) {
            self.onCapture = onCapture
        }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage {
                onCapture(image)
            }
            picker.dismiss(animated: true)
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            picker.dismiss(animated: true)
        }
    }
}
