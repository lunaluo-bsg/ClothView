import SwiftUI
import SwiftData

struct ClothingDetailView: View {
    @Environment(\.modelContext) private var context
    @Bindable var clothing: Clothing

    @State private var showEdit = false
    @State private var showPairPicker = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                hero
                infoSection
                pairSection
                if !clothing.notes.isEmpty {
                    notesSection
                }
            }
            .padding()
        }
        .navigationTitle(clothing.displayName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("编辑") { showEdit = true }
            }
        }
        .sheet(isPresented: $showEdit) {
            NavigationStack {
                ClothingFormView(mode: .edit(clothing))
            }
        }
        .sheet(isPresented: $showPairPicker) {
            NavigationStack {
                PairPickerView(target: clothing)
            }
        }
    }

    // MARK: - Hero 图
    private var hero: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20)
                .fill(Color(.secondarySystemBackground))
            if let img = ImageStore.load(clothing.imageFileName) {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 20))
            } else {
                Image(systemName: clothing.type.symbol)
                    .font(.system(size: 80))
                    .foregroundStyle(.secondary)
                    .frame(height: 280)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(minHeight: 280)
    }

    // MARK: - 详细信息
    private var infoSection: some View {
        VStack(spacing: 0) {
            row("类型", clothing.type.rawValue)
            row("品牌", clothing.brand.isEmpty ? "—" : clothing.brand)
            row("型号", clothing.model.isEmpty ? "—" : clothing.model)
            rowAny("颜色") {
                HStack(spacing: 6) {
                    Circle()
                        .fill(Color(hex: clothing.colorHex))
                        .frame(width: 16, height: 16)
                        .overlay(Circle().stroke(.gray.opacity(0.3)))
                    Text(clothing.colorName.isEmpty ? clothing.colorHex : clothing.colorName)
                }
            }
            row("季节",
                clothing.seasons.map(\.rawValue).joined(separator: " / "))
            row("厚度", clothing.thickness.rawValue)
            rowAny("喜欢程度") {
                HStack(spacing: 2) {
                    ForEach(1...5, id: \.self) { i in
                        Image(systemName: i <= clothing.rating ? "heart.fill" : "heart")
                            .foregroundStyle(.pink)
                            .font(.caption)
                    }
                }
            }
            row("购买年份", String(clothing.purchaseYear))
            row("价格",
                clothing.price > 0
                    ? "\(clothing.currency) \(String(format: "%.2f", clothing.price))"
                    : "—")
        }
        .padding(.vertical, 4)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func row(_ k: String, _ v: String) -> some View {
        rowAny(k) { Text(v).foregroundStyle(.secondary) }
    }

    private func rowAny<V: View>(_ k: String,
                                 @ViewBuilder _ value: () -> V) -> some View {
        VStack(spacing: 0) {
            HStack {
                Text(k).font(.subheadline)
                Spacer()
                value().font(.subheadline)
            }
            .padding(.horizontal)
            .padding(.vertical, 10)
            Divider().padding(.leading)
        }
    }

    // MARK: - 搭配
    private var pairSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("搭配 (\(clothing.pairsWith.count))")
                    .font(.headline)
                Spacer()
                Button {
                    showPairPicker = true
                } label: {
                    Label("管理", systemImage: "rectangle.stack.badge.plus")
                        .font(.subheadline)
                }
            }

            if clothing.pairsWith.isEmpty {
                Text("还没有搭配，点右上角「管理」添加。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                    .background(Color(.secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(clothing.pairsWith) { other in
                            NavigationLink(value: other) {
                                pairThumb(other)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
        .navigationDestination(for: Clothing.self) { c in
            ClothingDetailView(clothing: c)
        }
    }

    private func pairThumb(_ c: Clothing) -> some View {
        VStack(spacing: 4) {
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color(.tertiarySystemBackground))
                if let img = ImageStore.load(c.imageFileName) {
                    Image(uiImage: img)
                        .resizable().scaledToFill()
                } else {
                    Image(systemName: c.type.symbol)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 90, height: 90)
            .clipShape(RoundedRectangle(cornerRadius: 10))

            Text(c.displayName)
                .font(.caption)
                .lineLimit(1)
                .frame(width: 90)
        }
    }

    private var notesSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("备注").font(.headline)
            Text(clothing.notes)
                .font(.subheadline)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .background(Color(.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }
}

// MARK: - 搭配选择器
struct PairPickerView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Bindable var target: Clothing
    @Query(sort: [SortDescriptor(\Clothing.updatedAt, order: .reverse)])
    private var allItems: [Clothing]

    @State private var search = ""

    private var others: [Clothing] {
        allItems.filter { $0.persistentModelID != target.persistentModelID }
            .filter {
                search.isEmpty ||
                $0.displayName.localizedCaseInsensitiveContains(search) ||
                $0.brand.localizedCaseInsensitiveContains(search)
            }
    }

    var body: some View {
        List {
            ForEach(others) { c in
                let on = target.pairsWith.contains { $0.persistentModelID == c.persistentModelID }
                Button {
                    toggle(c, on: on)
                } label: {
                    HStack {
                        ZStack {
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color(.secondarySystemBackground))
                                .frame(width: 50, height: 50)
                            if let img = ImageStore.load(c.imageFileName) {
                                Image(uiImage: img)
                                    .resizable().scaledToFill()
                                    .frame(width: 50, height: 50)
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                            } else {
                                Image(systemName: c.type.symbol)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        VStack(alignment: .leading) {
                            Text(c.displayName).foregroundStyle(.primary)
                            Text("\(c.type.rawValue) · \(c.colorName.isEmpty ? c.colorHex : c.colorName)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: on ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(on ? Color.accentColor : .secondary)
                    }
                }
            }
        }
        .searchable(text: $search, prompt: "搜索可搭配的单品")
        .navigationTitle("管理搭配")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("完成") {
                    try? context.save()
                    dismiss()
                }.bold()
            }
        }
    }

    private func toggle(_ c: Clothing, on: Bool) {
        if on {
            target.pairsWith.removeAll { $0.persistentModelID == c.persistentModelID }
            c.pairsWith.removeAll { $0.persistentModelID == target.persistentModelID }
        } else {
            target.pairsWith.append(c)
            if !c.pairsWith.contains(where: { $0.persistentModelID == target.persistentModelID }) {
                c.pairsWith.append(target)
            }
        }
        target.updatedAt = Date()
        c.updatedAt = Date()
    }
}
