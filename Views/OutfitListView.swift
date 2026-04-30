import SwiftUI
import SwiftData

struct OutfitListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: [SortDescriptor(\Outfit.updatedAt, order: .reverse)])
    private var outfits: [Outfit]

    @State private var showAdd = false
    @State private var search = ""
    @State private var occasionFilter: Occasion? = nil

    private var filtered: [Outfit] {
        outfits.filter { o in
            if let f = occasionFilter, o.occasion != f { return false }
            if !search.isEmpty {
                let kw = search.lowercased()
                let hay = (o.displayName + " " + o.notes).lowercased()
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
                    list
                }
            }
            .navigationTitle("搭配 (\(outfits.count))")
            .searchable(text: $search, prompt: "搜索搭配")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAdd = true
                    } label: {
                        Image(systemName: "plus.circle.fill").font(.title2)
                    }
                }
            }
            .sheet(isPresented: $showAdd) {
                NavigationStack {
                    OutfitFormView(mode: .add)
                }
            }
            .navigationDestination(for: Outfit.self) { o in
                OutfitDetailView(outfit: o)
            }
        }
    }

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack {
                Menu {
                    Button("全部场合") { occasionFilter = nil }
                    Divider()
                    ForEach(Occasion.allCases) { o in
                        Button(o.rawValue) { occasionFilter = o }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(occasionFilter?.rawValue ?? "场合")
                        Image(systemName: "chevron.down")
                    }
                    .font(.subheadline)
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .background(occasionFilter != nil
                                ? Color.accentColor.opacity(0.2)
                                : Color(.secondarySystemBackground))
                    .foregroundStyle(occasionFilter != nil ? Color.accentColor : .primary)
                    .clipShape(Capsule())
                }
                if occasionFilter != nil {
                    Button {
                        occasionFilter = nil
                    } label: {
                        Label("清除", systemImage: "xmark.circle.fill").font(.caption)
                    }
                }
            }
            .padding(.horizontal).padding(.vertical, 8)
        }
    }

    private var list: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 160), spacing: 12)],
                      spacing: 12) {
                ForEach(filtered) { o in
                    NavigationLink(value: o) {
                        OutfitCard(outfit: o)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(12)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Spacer()
            Image(systemName: "rectangle.stack")
                .font(.system(size: 60))
                .foregroundStyle(.secondary)
            Text(outfits.isEmpty ? "还没有保存的搭配" : "没有匹配的搭配")
                .foregroundStyle(.secondary)
            if outfits.isEmpty {
                Button {
                    showAdd = true
                } label: {
                    Label("创建第一套搭配", systemImage: "plus")
                }
                .buttonStyle(.borderedProminent)
            }
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }
}

struct OutfitCard: View {
    let outfit: Outfit

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(.secondarySystemBackground))
                if let img = ImageStore.load(outfit.coverImageFileName) {
                    Image(uiImage: img)
                        .resizable().scaledToFill()
                } else {
                    Image(systemName: "rectangle.stack")
                        .font(.system(size: 40))
                        .foregroundStyle(.secondary)
                }
            }
            .frame(height: 160)
            .clipShape(RoundedRectangle(cornerRadius: 12))

            Text(outfit.displayName)
                .font(.subheadline).bold()
                .lineLimit(1)

            HStack(spacing: 6) {
                Text(outfit.occasion.rawValue)
                    .font(.caption2)
                    .padding(.horizontal, 6).padding(.vertical, 2)
                    .background(Color.accentColor.opacity(0.15))
                    .foregroundStyle(Color.accentColor)
                    .clipShape(Capsule())
                Text("\(outfit.items.count) 件")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                ForEach(0..<outfit.rating, id: \.self) { _ in
                    Image(systemName: "heart.fill")
                        .font(.system(size: 8))
                        .foregroundStyle(.pink)
                }
            }
        }
    }
}
