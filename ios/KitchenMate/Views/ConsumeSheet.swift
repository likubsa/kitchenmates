import SwiftUI
import SwiftData

/// 快速消耗输入窗口：输入「三个鸡蛋」→ 解析 → 选库存位置 → 确认扣减。
/// 与 Demo 同款策略：确认前不写库存，单位换算全部显式提示。
struct ConsumeSheet: View {
    @Environment(KitchenStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var text = ""
    @State private var segments: [ConsumeSegment] = []
    /// 每段选中的库存层（shelf.uuid）
    @State private var selectedShelf: [UUID] = []
    @State private var numberFormatter: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.maximumFractionDigits = 2
        return f
    }()

    /// 所有可存放食材的层（柜内层 + 门格）
    private var allShelves: [Shelf] {
        store.compartments.flatMap { $0.allStorageSlots }.map(\.shelf)
    }

    private var canConfirm: Bool {
        !segments.isEmpty && segments.indices.allSatisfy { i in
            guard let item = matchedItem(at: i) else { return false }
            let to = item.unit.isEmpty ? segments[i].editUnit : item.unit
            // 单位不能直接换算时禁止确认，避免"提示成功但什么都没扣"
            return ConsumeParser.convert(qty: segments[i].editQty,
                                         from: segments[i].editUnit,
                                         to: to).ok
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    TextField("例如：三个鸡蛋、200克鸡胸肉", text: $text)
                        .onChange(of: text) { _, newValue in
                            rebuild(newValue)
                        }
                    HStack(spacing: 6) {
                        ForEach(["三个鸡蛋", "200克鸡胸肉", "两根黄瓜", "鸡蛋3个"], id: \.self) { sample in
                            Button(sample) { text = sample; rebuild(sample) }
                                .font(.system(size: 10.5))
                                .padding(.horizontal, 8).padding(.vertical, 5)
                                .background(Capsule().strokeBorder(Color(hex: "D3C4B4"), lineWidth: 1))
                                .foregroundStyle(Color(hex: "8A7A62"))
                                .buttonStyle(.plain)
                        }
                    }
                } header: {
                    Text("消耗了什么")
                } footer: {
                    Text("输入后展示识别结果与换算说明；点「确认扣减」前不会改动库存。多项用逗号分隔。")
                }

                if !segments.isEmpty {
                    Section("识别结果") {
                        ForEach(segments.indices, id: \.self) { i in
                            segmentCard(i)
                        }
                    }
                }
            }
            .navigationTitle("快速消耗")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("确认扣减") { confirm() }
                        .disabled(!canConfirm)
                        .fontWeight(.semibold)
                }
            }
        }
    }

    private func rebuild(_ value: String) {
        let parsed = ConsumeParser.parseAll(value)
        segments = parsed
        selectedShelf = parsed.map { seg in
            let target = ConsumeParser.canonicalName(seg.name)
            // 默认选柜内层中名称最匹配的，其次任意层
            let matches = allShelves.filter { shelf in
                shelf.items.contains { item in
                    let n = ConsumeParser.canonicalName(item.name)
                    return n == target || n.contains(target) || target.contains(n)
                }
            }
            return matches.first { $0.door == nil }?.uuid ?? matches.first?.uuid ?? UUID()
        }
        // 输入了食材名但没写单位时，自动预填库存单位（避免"鸡胸肉"显示空单位、扣减失效）
        for i in segments.indices where segments[i].editUnit.isEmpty {
            if let item = matchedItem(at: i), !item.unit.isEmpty {
                segments[i].editUnit = item.unit
            }
        }
    }

    private func selectedShelf(at i: Int) -> Shelf? {
        guard i < selectedShelf.count else { return nil }
        return allShelves.first { $0.uuid == selectedShelf[i] }
    }

    /// 当前段在所选层里真正匹配到的食材（取单位必须用这个，不能取该层第一个食材）
    private func matchedItem(at i: Int) -> FoodItem? {
        guard i < segments.count, let shelf = selectedShelf(at: i) else { return nil }
        let target = ConsumeParser.canonicalName(segments[i].name)
        return shelf.items.first { item in
            let n = ConsumeParser.canonicalName(item.name)
            return n == target || n.contains(target) || target.contains(n)
        }
    }

    @ViewBuilder
    private func segmentCard(_ i: Int) -> some View {
        let seg = segments[i]
        let matched = matchedItem(at: i)
        let conv = matched.map {
            ConsumeParser.convert(qty: seg.editQty,
                                  from: seg.editUnit,
                                  to: $0.unit.isEmpty ? seg.editUnit : $0.unit)
        }
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(seg.raw).font(.system(size: 13, weight: .bold))
                Spacer()
                Text("识别为 \(seg.name)").font(.system(size: 10.5)).foregroundStyle(Theme.muted)
            }

            Picker("库存位置", selection: Binding(
                get: { selectedShelf[i] },
                set: { selectedShelf[i] = $0 }
            )) {
                ForEach(allShelves, id: \.uuid) { shelf in
                    Text(shelf.locationText).tag(shelf.uuid)
                }
            }
            .pickerStyle(.menu)
            .font(.system(size: 11.5))

            HStack(spacing: 10) {
                HStack {
                    Text("数量").font(.system(size: 10)).foregroundStyle(Theme.muted)
                    TextField("数量", value: Binding(
                        get: { segments[i].editQty },
                        set: { segments[i].editQty = $0 }
                    ), formatter: numberFormatter)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 70)
                }
                HStack {
                    Text("单位").font(.system(size: 10)).foregroundStyle(Theme.muted)
                    TextField(matched?.unit ?? "单位", text: Binding(
                        get: { segments[i].editUnit },
                        set: { segments[i].editUnit = $0 }
                    ))
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 60)
                }
            }

            if let conv, !conv.note.isEmpty {
                Text(conv.note)
                    .font(.system(size: 10.5))
                    .foregroundStyle(conv.ok ? Theme.ink2 : Theme.danger)
            }
            if seg.isPartial {
                Text("没识别到数量，先按 1 计")
                    .font(.system(size: 10.5)).foregroundStyle(Theme.ink2)
            }
        }
        .padding(.vertical, 4)
    }

    private func confirm() {
        var changed = 0, removed = 0
        for i in segments.indices {
            guard let shelf = selectedShelf(at: i) else { continue }
            let result = store.consume(seg: segments[i], in: shelf)
            changed += result.changed
            removed += result.removed
        }
        dismiss()
        store.flash("已扣减 \(changed) 项\(removed > 0 ? " · 用完移除 \(removed) 项" : "")")
    }
}
