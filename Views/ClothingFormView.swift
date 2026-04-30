import SwiftUI
import SwiftData
import PhotosUI

enum FormMode {
    case add
    case edit(Clothing)
}

struct ClothingFormView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    let mode: FormMode

    // 表单字段
    @State private var name = ""
    @State private var type: ClothingType = .top
    @State private var brand = ""
    @State private var model = ""
    @State private var seasons: Set<Season> = [.allSeason]
    @State private var thickness: Thickness = .medium
    @State private var color: Color = .gray
    @State private var colorName = ""
    @State private var rating: Int = 3
    @State private var purchaseYear: Int = Calendar.current.component(.year, from: Date())
    @State private var price: String = ""
    @State private var currency: String = "CNY"
    @State private var notes = ""

    // 图片
    @State private var photoItem: PhotosPickerItem?
    @State private var pickedImage: UIImage?
    @State private var existingImageName: String?

    private var isEdit: Bool {
        if case .edit = mode { return true } else { return false }
    }

    var body: some View {
        Form {
            // MARK: 图片
            Section("照片") {
                photoSection
            }

            // MARK: 基本
            Section("基本信息") {
                TextField("名称（如：米色风衣）", text: $name)
                Picker("类型", selection: $type) {
                    ForEach(ClothingType.allCases) { t in
                        Text(t.rawValue).tag(t)
                    }
                }
                TextField("品牌", text: $brand)
                TextField("型号 / 款号", text: $model)
            }

            // MARK: 季节 / 厚度
            Section("季节 & 厚度") {
                seasonPicker
                Picker("厚度", selection: $thickness) {
                    ForEach(Thickness.allCases) { t in
                        Text(t.rawValue).tag(t)
                    }
                }
            }

            // MARK: 颜色
            Section("颜色") {
                ColorPicker("主色调", selection: $color, supportsOpacity: false)
                TextField("颜色名（如：雾霾蓝）", text: $colorName)
            }

            // MARK: 偏好
            Section("我的偏好") {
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
                Stepper("购买年份: \(String(purchaseYear))",
                        value: $purchaseYear,
                        in: 1990...Calendar.current.component(.year, from: Date()))
                HStack {
                    TextField("价格", text: $price)
                        .keyboardType(.decimalPad)
                    Picker("", selection: $currency) {
                        ForEach(["CNY", "USD", "EUR", "JPY", "HKD", "GBP"], id: \.self) {
                            Text($0).tag($0)
                        }
                    }
                    .pickerStyle(.menu)
                    .labelsHidden()
                }
            }

            Section("备注") {
                TextField("备注（搭配灵感、保养提示...）",
                          text: $notes, axis: .vertical)
                    .lineLimit(3...6)
            }

            if case .edit(let c) = mode {
                Section {
                    Button(role: .destructive) {
                        delete(c)
                    } label: {
                        Label("删除这件衣服", systemImage: "trash")
                    }
                }
            }
        }
        .navigationTitle(isEdit ? "编辑" : "添加衣服")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("取消") { dismiss() }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("保存") { save() }
                    .bold()
                    .disabled(name.isEmpty && brand.isEmpty)
            }
        }
        .onAppear(perform: loadInitial)
        .onChange(of: photoItem) { _, new in
            Task {
                if let new,
                   let data = try? await new.loadTransferable(type: Data.self),
                   let img = UIImage(data: data) {
                    pickedImage = img
                }
            }
        }
    }

    // MARK: - 图片
    private var photoSection: some View {
        VStack {
            ZStack {
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color(.secondarySystemBackground))
                    .frame(height: 220)

                if let img = pickedImage ?? ImageStore.load(existingImageName) {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFit()
                        .frame(maxHeight: 220)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                } else {
                    VStack(spacing: 6) {
                        Image(systemName: "photo.badge.plus")
                            .font(.largeTitle)
                        Text("点击下方选择/拍摄照片")
                            .font(.footnote)
                    }
                    .foregroundStyle(.secondary)
                }
            }

            HStack {
                PhotosPicker(selection: $photoItem,
                             matching: .images,
                             photoLibrary: .shared()) {
                    Label("从相册选择", systemImage: "photo.on.rectangle")
                }
                .buttonStyle(.bordered)

                Spacer()

                if pickedImage != nil || existingImageName != nil {
                    Button(role: .destructive) {
                        pickedImage = nil
                        existingImageName = nil
                        photoItem = nil
                    } label: {
                        Label("移除", systemImage: "trash")
                    }
                    .buttonStyle(.bordered)
                }
            }
        }
    }

    // MARK: - 季节多选
    private var seasonPicker: some View {
        VStack(alignment: .leading) {
            Text("适合穿的季节（可多选）")
                .font(.footnote).foregroundStyle(.secondary)
            HStack {
                ForEach(Season.allCases) { s in
                    let on = seasons.contains(s)
                    Button {
                        if on {
                            seasons.remove(s)
                        } else {
                            if s == .allSeason {
                                seasons = [.allSeason]
                            } else {
                                seasons.remove(.allSeason)
                                seasons.insert(s)
                            }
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

    // MARK: - 数据加载与保存
    private func loadInitial() {
        guard case .edit(let c) = mode else { return }
        name = c.name
        type = c.type
        brand = c.brand
        model = c.model
        seasons = Set(c.seasons)
        if seasons.isEmpty { seasons = [.allSeason] }
        thickness = c.thickness
        color = Color(hex: c.colorHex)
        colorName = c.colorName
        rating = c.rating
        purchaseYear = c.purchaseYear
        price = c.price == 0 ? "" : String(c.price)
        currency = c.currency
        notes = c.notes
        existingImageName = c.imageFileName
    }

    private func save() {
        // 处理图片
        var fileName = existingImageName
        if let pickedImage {
            // 替换图片：删旧存新
            ImageStore.delete(existingImageName)
            fileName = ImageStore.save(pickedImage)
        } else if existingImageName == nil {
            // 用户主动移除
            // 已有的图片如果之前删除过, 需要清理实体引用
            // 这里 fileName 已经是 nil
            if case .edit(let c) = mode, c.imageFileName != nil {
                ImageStore.delete(c.imageFileName)
            }
        }

        switch mode {
        case .add:
            let c = Clothing(
                name: name,
                type: type,
                brand: brand,
                model: model,
                seasons: Array(seasons),
                thickness: thickness,
                colorHex: color.toHex(),
                colorName: colorName,
                imageFileName: fileName,
                rating: rating,
                purchaseYear: purchaseYear,
                price: Double(price) ?? 0,
                currency: currency,
                notes: notes
            )
            context.insert(c)
        case .edit(let c):
            c.name = name
            c.type = type
            c.brand = brand
            c.model = model
            c.seasons = Array(seasons)
            c.thickness = thickness
            c.colorHex = color.toHex()
            c.colorName = colorName
            c.imageFileName = fileName
            c.rating = rating
            c.purchaseYear = purchaseYear
            c.price = Double(price) ?? 0
            c.currency = currency
            c.notes = notes
            c.updatedAt = Date()
        }

        try? context.save()
        dismiss()
    }

    private func delete(_ c: Clothing) {
        ImageStore.delete(c.imageFileName)
        // 解除搭配关系
        for partner in c.pairsWith {
            partner.pairsWith.removeAll { $0 === c }
        }
        context.delete(c)
        try? context.save()
        dismiss()
    }
}
