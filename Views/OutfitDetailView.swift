import SwiftUI
import SwiftData

struct OutfitDetailView: View {
    @Environment(\.modelContext) private var context
    @Bindable var outfit: Outfit
    @State private var showEdit = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                hero
                meta
                itemsSection
                actions
                if !outfit.notes.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("备注").font(.headline)
                        Text(outfit.notes)
                            .font(.subheadline)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding()
                            .background(Color(.secondarySystemBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }
            }
            .padding()
        }
        .navigationTitle(outfit.displayName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("编辑") { showEdit = true }
            }
        }
        .sheet(isPresented: $showEdit) {
            NavigationStack {
                OutfitFormView(mode: .edit(outfit))
            }
        }
    }

    private var hero: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20)
                .fill(Color(.secondarySystemBackground))
            if let img = ImageStore.load(outfit.coverImageFileName) {
                Image(uiImage: img)
                    .resizable().scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 20))
            } else {
                Image(systemName: "rectangle.stack")
                    .font(.system(size: 80))
                    .foregroundStyle(.secondary)
                    .frame(height: 280)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(minHeight: 280)
    }

    private var meta: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Label(outfit.occasion.rawValue, systemImage: "tag")
                    .font(.caption)
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(Color.accentColor.opacity(0.15))
                    .foregroundStyle(Color.accentColor)
                    .clipShape(Capsule())
                Text(outfit.seasons.map(\.rawValue).joined(separator: " / "))
                    .font(.caption).foregroundStyle(.secondary)
                Spacer()
                HStack(spacing: 2) {
                    ForEach(1...5, id: \.self) { i in
                        Image(systemName: i <= outfit.rating ? "heart.fill" : "heart")
                            .foregroundStyle(.pink).font(.caption)
                    }
                }
            }
            if let last = outfit.lastWornAt {
                Text("上次穿: \(last.formatted(date: .abbreviated, time: .omitted))")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private var itemsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("包含单品 (\(outfit.items.count))").font(.headline)
            if outfit.items.isEmpty {
                Text("还没有添加单品")
                    .font(.footnote).foregroundStyle(.secondary)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(outfit.items) { c in
                            NavigationLink(value: c) {
                                VStack(spacing: 4) {
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 10)
                                            .fill(Color(.tertiarySystemBackground))
                                        if let img = ImageStore.load(c.imageFileName) {
                                            Image(uiImage: img).resizable().scaledToFill()
                                        } else {
                                            Image(systemName: c.type.symbol)
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                    .frame(width: 100, height: 100)
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                                    Text(c.displayName)
                                        .font(.caption).lineLimit(1)
                                        .frame(width: 100)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .navigationDestination(for: Clothing.self) { c in
                    ClothingDetailView(clothing: c)
                }
            }
        }
    }

    private var actions: some View {
        HStack {
            Button {
                outfit.lastWornAt = Date()
                outfit.updatedAt = Date()
                try? context.save()
            } label: {
                Label("今天穿了这套", systemImage: "checkmark.seal")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
        }
    }
}
