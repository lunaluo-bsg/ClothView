import SwiftUI
import SwiftData

struct ClothingListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: [SortDescriptor(\Clothing.updatedAt, order: .reverse)])
    private var items: [Clothing]

    @State private var search: String = ""
    @State private var typeFilter: ClothingType? = nil
    @State private var seasonFilter: Season? = nil
    @State private var showAdd = false

    private var filtered: [Clothing] {
        items.filter { c in
            if let t = typeFilter, c.type != t { return false }
            if let s = seasonFilter, !c.seasons.contains(s) { return false }
            if !search.isEmpty {
                let kw = search.lowercased()
                let hay = [c.name, c.brand, c.model, c.colorName, c.notes]
                    .joined(separator: " ").lowercased()
                if !hay.contains(kw) { return false }
            }
            return true
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                filterBar
                if filtered.isEmpty {
                    emptyState
                } else {
                    grid
                }
            }
            .navigationTitle("我的衣橱 (\(items.count))")
            .searchable(text: $search, prompt: "搜索名称 / 品牌 / 颜色")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAdd = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title2)
                    }
                }
            }
            .sheet(isPresented: $showAdd) {
                NavigationStack {
                    ClothingFormView(mode: .add)
                }
            }
        }
    }

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Menu {
                    Button("全部类型") { typeFilter = nil }
                    Divider()
                    ForEach(ClothingType.allCases) { t in
                        Button(t.rawValue) { typeFilter = t }
                    }
                } label: {
                    chip(typeFilter?.rawValue ?? "类型",
                         active: typeFilter != nil)
                }

                Menu {
                    Button("全部季节") { seasonFilter = nil }
                    Divider()
                    ForEach(Season.allCases) { s in
                        Button(s.rawValue) { seasonFilter = s }
                    }
                } label: {
                    chip(seasonFilter?.rawValue ?? "季节",
                         active: seasonFilter != nil)
                }

                if typeFilter != nil || seasonFilter != nil {
                    Button {
                        typeFilter = nil; seasonFilter = nil
                    } label: {
                        Label("清除", systemImage: "xmark.circle.fill")
                            .font(.caption)
                    }
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
        }
    }

    private func chip(_ text: String, active: Bool) -> some View {
        HStack(spacing: 4) {
            Text(text)
            Image(systemName: "chevron.down")
        }
        .font(.subheadline)
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(active ? Color.accentColor.opacity(0.2) : Color(.secondarySystemBackground))
        .foregroundStyle(active ? Color.accentColor : .primary)
        .clipShape(Capsule())
    }

    private var grid: some View {
        ScrollView {
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 150), spacing: 12)],
                spacing: 12
            ) {
                ForEach(filtered) { c in
                    NavigationLink(value: c) {
                        ClothingCard(clothing: c)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(12)
        }
        .navigationDestination(for: Clothing.self) { c in
            ClothingDetailView(clothing: c)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Spacer()
            Image(systemName: "tshirt")
                .font(.system(size: 60))
                .foregroundStyle(.secondary)
            Text(items.isEmpty ? "还没有衣服记录" : "没有符合条件的结果")
                .foregroundStyle(.secondary)
            if items.isEmpty {
                Button {
                    showAdd = true
                } label: {
                    Label("添加第一件衣服", systemImage: "plus")
                }
                .buttonStyle(.borderedProminent)
            }
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - 卡片
struct ClothingCard: View {
    let clothing: Clothing

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(.secondarySystemBackground))
                if let img = ImageStore.load(clothing.imageFileName) {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFill()
                } else {
                    Image(systemName: clothing.type.symbol)
                        .font(.system(size: 40))
                        .foregroundStyle(.secondary)
                }
            }
            .frame(height: 150)
            .clipShape(RoundedRectangle(cornerRadius: 12))

            Text(clothing.displayName)
                .font(.subheadline).bold()
                .lineLimit(1)
            HStack(spacing: 6) {
                Circle()
                    .fill(Color(hex: clothing.colorHex))
                    .frame(width: 10, height: 10)
                    .overlay(Circle().stroke(.gray.opacity(0.3)))
                Text(clothing.type.rawValue)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                ForEach(0..<clothing.rating, id: \.self) { _ in
                    Image(systemName: "heart.fill")
                        .font(.system(size: 8))
                        .foregroundStyle(.pink)
                }
            }
        }
    }
}
