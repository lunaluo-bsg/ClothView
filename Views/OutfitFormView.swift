import SwiftUI
import SwiftData

enum OutfitFormMode {
    case add
    case edit(Outfit)
}

struct OutfitFormView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    let mode: OutfitFormMode

    @State private var name = ""
    @State private var occasion: Occasion = .daily
    @State private var seasons: Set<Season> = [.allSeason]
    @State private var rating: Int = 3
    @State private var notes = ""
    @State private var selectedItems: [Clothing] = []
    @State private var showItemPicker = false

    private var isEdit: Bool {
        if case .edit = mode { return true } else { return false }
    }

    var body: some View {
        Form {
            Section("基本信息") {
                TextField("名称（如：春日通勤 1）", text: $name)
                Picker("场合", selection: $occasion) {
                    ForEach(Occasion.allCases) { o in Text(o.rawValue).tag(o) }
                }
                seasonPicker
                HStack {
                    Text("喜欢程度")
                    Spacer()
                    HStack(spacing: 4) {
                        ForEach(1...5, id: \.self) { i in
                            Image(systemName: i <= rating ? "heart.fill" : "heart")
                                .foregroundStyle(.pink)
                                .onTapGesture { rating = i }
                        }
                    }
                }
            }

            Section {
                if selectedItems.isEmpty {
                    Text("还没添加单品")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(selectedItems) { c in
                        HStack {
                            ZStack {
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(Color(.secondarySystemBackground))
                                    .frame(width: 44, height: 44)
                                if let img = ImageStore.load(c.imageFileName) {
                                    Image(uiImage: img).resizable().scaledToFill()
                                        .frame(width: 44, height: 44)
                                        .clipShape(RoundedRectangle(cornerRadius: 8))
                                } else {
                                    Image(systemName: c.type.symbol)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            VStack(alignment: .leading) {
                                Text(c.displayName)
                                Text(c.type.rawValue).font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                    .onDelete { idx in selectedItems.remove(atOffsets: idx) }
                }
                Button {
                    showItemPicker = true
                } label: {
                    Label("添加单品", systemImage: "plus")
                }
            } header: {
                Text("包含单品 (\(selectedItems.count))")
            }

            Section("备注") {
                TextField("备注", text: $notes, axis: .vertical)
                    .lineLimit(3...6)
            }

            if case .edit(let o) = mode {
                Section {
                    Button(role: .destructive) {
                        delete(o)
                    } label: {
                        Label("删除这套搭配", systemImage: "trash")
                    }
                }
            }
        }
        .navigationTitle(isEdit ? "编辑搭配" : "新建搭配")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("取消") { dismiss() }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("保存") { save() }.bold()
            }
        }
        .sheet(isPresented: $showItemPicker) {
            NavigationStack {
                ClothingPickerView(selected: $selectedItems)
            }
        }
        .onAppear(perform: loadInitial)
    }

    private var seasonPicker: some View {
        VStack(alignment: .leading) {
            Text("适合的季节").font(.footnote).foregroundStyle(.secondary)
            HStack {
                ForEach(Season.allCases) { s in
                    let on = seasons.contains(s)
                    Button {
                        if on { seasons.remove(s) }
                        else {
                            if s == .allSeason { seasons = [.allSeason] }
                            else { seasons.remove(.allSeason); seasons.insert(s) }
                        }
                        if seasons.isEmpty { seasons = [.allSeason] }
                    } label: {
                        Text(s.rawValue)
                            .font(.subheadline)
                            .padding(.horizontal, 10).padding(.vertical, 6)
                            .background(on ? Color.accentColor.opacity(0.25) : Color(.tertiarySystemBackground))
                            .foregroundStyle(on ? Color.accentColor : .primary)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func loadInitial() {
        guard case .edit(let o) = mode else { return }
        name = o.name
        occasion = o.occasion
        seasons = Set(o.seasons)
        if seasons.isEmpty { seasons = [.allSeason] }
        rating = o.rating
        notes = o.notes
        selectedItems = o.items
    }

    private func save() {
        switch mode {
        case .add:
            let o = Outfit(
                name: name,
                occasion: occasion,
                seasons: Array(seasons),
                notes: notes,
                rating: rating,
                items: selectedItems
            )
            context.insert(o)
        case .edit(let o):
            o.name = name
            o.occasion = occasion
            o.seasons = Array(seasons)
            o.notes = notes
            o.rating = rating
            o.items = selectedItems
            o.updatedAt = Date()
        }
        try? context.save()
        dismiss()
    }

    private func delete(_ o: Outfit) {
        context.delete(o)
        try? context.save()
        dismiss()
    }
}

// MARK: - 单品选择器（多选）
struct ClothingPickerView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selected: [Clothing]
    @Query(sort: [SortDescriptor(\Clothing.updatedAt, order: .reverse)])
    private var allItems: [Clothing]
    @State private var search = ""

    private var filtered: [Clothing] {
        guard !search.isEmpty else { return allItems }
        return allItems.filter {
            $0.displayName.localizedCaseInsensitiveContains(search) ||
            $0.brand.localizedCaseInsensitiveContains(search) ||
            $0.type.rawValue.contains(search)
        }
    }

    var body: some View {
        List {
            ForEach(filtered) { c in
                let on = selected.contains { $0.persistentModelID == c.persistentModelID }
                Button {
                    if on {
                        selected.removeAll { $0.persistentModelID == c.persistentModelID }
                    } else {
                        selected.append(c)
                    }
                } label: {
                    HStack {
                        ZStack {
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color(.secondarySystemBackground))
                                .frame(width: 50, height: 50)
                            if let img = ImageStore.load(c.imageFileName) {
                                Image(uiImage: img).resizable().scaledToFill()
                                    .frame(width: 50, height: 50)
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                            } else {
                                Image(systemName: c.type.symbol).foregroundStyle(.secondary)
                            }
                        }
                        VStack(alignment: .leading) {
                            Text(c.displayName).foregroundStyle(.primary)
                            Text("\(c.type.rawValue) · \(c.thickness.rawValue)")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: on ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(on ? Color.accentColor : .secondary)
                    }
                }
            }
        }
        .searchable(text: $search, prompt: "搜索单品")
        .navigationTitle("选择单品 (\(selected.count))")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("完成") { dismiss() }.bold()
            }
        }
    }
}
