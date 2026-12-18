import SwiftUI
import SwiftData

// MARK: - 厨房页

struct KitchenView: View {
    @Environment(KitchenStore.self) private var store
    @State private var showingAddSheet = false

    var body: some View {
        @Bindable var store = store

        ScrollView {
            VStack(spacing: 16) {
                SegmentBar(items: KitchenSection.allCases,
                           title: { $0.title },
                           badge: { section in
                               store.kitchenItems(in: section).filter(\.isOwned).count
                           },
                           selection: $store.kitchenSection)

                HStack {
                    Text(store.kitchenSection.title)
                        .font(.system(size: 16, weight: .bold))
                    Spacer()
                    Button {
                        showingAddSheet = true
                    } label: {
                        Text("＋ 添加").font(.system(size: 12.5, weight: .medium))
                    }
                }

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 8)], spacing: 8) {
                    ForEach(store.kitchenItems(in: store.kitchenSection)) { item in
                        KitchenItemTile(item: item)
                    }
                    Button {
                        showingAddSheet = true
                    } label: {
                        VStack(spacing: 5) {
                            Image(systemName: "plus")
                                .font(.system(size: 19, weight: .light))
                            Text("添加")
                                .font(.system(size: 11.5, weight: .semibold))
                        }
                        .foregroundStyle(Theme.muted)
                        .frame(maxWidth: .infinity, minHeight: 88)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(Theme.line, style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                        )
                    }
                    .buttonStyle(.plain)
                }

                HintBanner(icon: "frying.pan",
                          text: "点击卡片可切换「有 / 没有」。这些信息会直接影响推荐结果——比如没有烤箱，就不会再推烤箱类菜品。")

                HintBanner(icon: "photo",
                          text: "点卡片左下角的相机按钮，可把厨具/调料替换成真实照片——图片压缩后存本地，离线也能显示；联网后同步到云端图库。")

                summaryCard
            }
            .padding(.horizontal, 18)
            .padding(.top, 4)
            .padding(.bottom, 24)
        }
        .background(Theme.bg)
        .navigationTitle("厨房清单")
        .sheet(isPresented: $showingAddSheet) {
            AddKitchenItemSheet()
        }
        .sheet(item: $store.showingImagePickerFor) { item in
            KitchenImagePickerView(item: item)
        }
    }

    private var summaryCard: some View {
        let items = store.kitchenItems(in: store.kitchenSection)
        let owned = items.filter(\.isOwned).count
        return HStack(spacing: 12) {
            FoodBadge(text: "\(owned)",
                      color: Theme.accent, size: 30)
                .font(.system(size: 13, weight: .bold))
            VStack(alignment: .leading, spacing: 2) {
                Text("\(store.kitchenSection.title) · 共 \(items.count) 项")
                    .font(.system(size: 14, weight: .semibold))
                Text("已拥有 \(owned) 项，未拥有 \(items.count - owned) 项")
                    .font(.system(size: 11.5))
                    .foregroundStyle(Theme.muted)
            }
            Spacer()
        }
        .card()
    }
}

// MARK: - 厨房物品磁贴

struct KitchenItemTile: View {
    @Environment(KitchenStore.self) private var store
    let item: KitchenItem

    private var tint: Color {
        switch item.kind {
        case .cookware: return Theme.cold
        case .seasoning: return Color(hex: "8A6BA8")
        case .staple: return Color(hex: "A8894E")
        }
    }

    var body: some View {
        Button {
            store.toggle(kitchenItem: item)
        } label: {
            VStack(spacing: 7) {
                ZStack(alignment: .topTrailing) {
                    // 有真实图片时显示缩略图，否则显示首字徽标
                    if let img = store.image(for: item) {
                        Image(uiImage: img)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 46, height: 46)
                            .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                    } else {
                        FoodBadge(text: item.name, color: tint, size: 30)
                            .font(.system(size: 13, weight: .bold))
                    }
                    if item.isOwned {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 15))
                            .foregroundStyle(Theme.success)
                            .background(Circle().fill(.white).scaleEffect(0.7))
                            .offset(x: 5, y: -4)
                    }
                }
                Text(item.name)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                Text(item.isOwned ? (item.quantityText.isEmpty ? "已有" : "有 · \(item.quantityText)") : "没有")
                    .font(.system(size: 10))
                    .foregroundStyle(Theme.muted)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 11)
            .padding(.bottom, 26)
            .padding(.horizontal, 8)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Theme.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(Color(hex: "EFEAE1"), lineWidth: 1)
            )
            .opacity(item.isOwned ? 1 : 0.45)
            .overlay(alignment: .bottomLeading) {
                // 相机按钮：替换为真实图片
                Button {
                    store.showingImagePickerFor = item
                } label: {
                    Image(systemName: "camera.fill")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 21, height: 21)
                        .background(Circle().fill(Color.black.opacity(0.55)))
                }
                .buttonStyle(.plain)
                .padding(6)
                .accessibilityLabel("为\(item.name)更换实物图片")
            }
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button {
                store.showingImagePickerFor = item
            } label: {
                Label(item.hasImage ? "更换图片" : "用真实图片替换", systemImage: "camera")
            }
            Button(role: .destructive) {
                store.delete(kitchenItem: item)
            } label: {
                Label("删除", systemImage: "trash")
            }
        }
    }
}

// MARK: - 添加厨房物品

struct AddKitchenItemSheet: View {
    @Environment(KitchenStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var quantity = ""
    @State private var kind: KitchenItemKind = .cookware
    @State private var searchText = ""

    private let library: [KitchenItemKind: [String]] = [
        .cookware: ["炒锅", "汤锅", "蒸锅", "烤箱", "微波炉", "平底锅", "砂锅", "空气炸锅",
                    "电饭煲", "破壁机", "奶锅", "刀具砧板", "打蛋器", "保鲜盒", "焯水篮",
                    "量勺量杯", "漏勺", "削皮刀", "厨房秤", "面包机"],
        .seasoning: ["盐", "糖", "生抽", "老抽", "蚝油", "食用油", "香油", "料酒", "白胡椒粉",
                     "鸡精", "豆瓣酱", "番茄酱", "咖喱块", "花椒", "八角", "白芝麻",
                     "蒸鱼豉油", "柠檬汁", "鱼露", "十三香"],
        .staple: ["大米", "面粉", "挂面", "食用油", "白糖", "淀粉", "红豆", "绿豆",
                  "燕麦片", "糯米", "面条", "玉米油", "橄榄油", "意面"]
    ]

    var body: some View {
        NavigationStack {
            Form {
                Section("分类") {
                    Picker("分类", selection: $kind) {
                        ForEach(KitchenItemKind.allCases, id: \.self) { k in
                            Text(k.displayName).tag(k)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("常用物品") {
                    let candidates = library[kind, default: []]
                        .filter { searchText.isEmpty || $0.contains(searchText) }
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 92), spacing: 8)], spacing: 8) {
                        ForEach(candidates, id: \.self) { candidate in
                            Button {
                                add(candidate)
                            } label: {
                                Text(candidate)
                                    .font(.system(size: 12.5, weight: .medium))
                                    .foregroundStyle(Theme.ink2)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 7)
                                    .background(
                                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                                            .fill(Color(hex: "EAE5DC"))
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section("自定义新增") {
                    TextField("名称", text: $name)
                    TextField("数量（可选）", text: $quantity)
                }
            }
            .navigationTitle("添加厨房物品")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, prompt: "搜索")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("添加") {
                        add(name, qty: quantity)
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    private func add(_ itemName: String, qty: String = "") {
        let trimmed = itemName.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        store.addKitchenItem(name: trimmed, kind: kind, quantity: qty)
        if kind == .cookware || kind == .seasoning || kind == .staple {
            // 已在库中的不重复添加，提示即可
        }
        dismiss()
    }
}
