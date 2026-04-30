import Foundation
import SwiftData

// MARK: - 衣服类型
enum ClothingType: String, Codable, CaseIterable, Identifiable {
    case top        = "上衣"
    case tShirt     = "T恤"
    case shirt      = "衬衫"
    case sweater    = "毛衣/针织"
    case hoodie     = "卫衣"
    case jacket     = "夹克/外套"
    case coat       = "大衣/羽绒服"
    case dress      = "连衣裙"
    case skirt      = "半身裙"
    case pants      = "裤子"
    case jeans      = "牛仔裤"
    case shorts     = "短裤"
    case underwear  = "内衣/家居服"
    case shoes      = "鞋子"
    case bag        = "包包"
    case accessory  = "配饰"
    case other      = "其他"

    var id: String { rawValue }
    var symbol: String {
        switch self {
        case .shoes: return "shoe"
        case .bag: return "bag"
        case .accessory: return "sparkles"
        case .dress, .skirt: return "figure.dress"
        default: return "tshirt"
        }
    }
}

// MARK: - 季节 / 厚度
enum Season: String, Codable, CaseIterable, Identifiable {
    case spring = "春"
    case summer = "夏"
    case autumn = "秋"
    case winter = "冬"
    case allSeason = "四季"
    var id: String { rawValue }
}

enum Thickness: String, Codable, CaseIterable, Identifiable {
    case ultraThin = "超薄"
    case thin      = "薄"
    case medium    = "中等"
    case thick     = "厚"
    case ultraThick = "加厚"
    var id: String { rawValue }
}

// MARK: - 衣服模型
@Model
final class Clothing {
    // 必填基本信息
    var name: String
    var typeRaw: String
    var brand: String
    var model: String          // 型号 / 款号

    // 季节与厚度
    var seasonsRaw: [String]   // 适合穿的季节，可多选
    var thicknessRaw: String

    // 视觉
    var colorHex: String       // 主色 (#RRGGBB)
    var colorName: String      // 颜色名 (如 "雾霾蓝")
    var imageFileName: String? // 本地图片文件名（保存在沙盒 Documents/photos/）

    // 个人偏好
    var rating: Int            // 喜欢程度 0-5
    var purchaseYear: Int      // 哪年买的
    var price: Double          // 价格
    var currency: String       // 币种, 默认 CNY
    var notes: String          // 备注

    // 元数据
    var createdAt: Date
    var updatedAt: Date

    // 搭配关系（多对多自关联，双向同步在业务层维护；CloudKit 要求有默认值）
    @Relationship var pairsWith: [Clothing] = []

    init(
        name: String = "",
        type: ClothingType = .top,
        brand: String = "",
        model: String = "",
        seasons: [Season] = [.allSeason],
        thickness: Thickness = .medium,
        colorHex: String = "#CCCCCC",
        colorName: String = "",
        imageFileName: String? = nil,
        rating: Int = 3,
        purchaseYear: Int = Calendar.current.component(.year, from: Date()),
        price: Double = 0,
        currency: String = "CNY",
        notes: String = "",
        pairsWith: [Clothing] = []
    ) {
        self.name = name
        self.typeRaw = type.rawValue
        self.brand = brand
        self.model = model
        self.seasonsRaw = seasons.map(\.rawValue)
        self.thicknessRaw = thickness.rawValue
        self.colorHex = colorHex
        self.colorName = colorName
        self.imageFileName = imageFileName
        self.rating = rating
        self.purchaseYear = purchaseYear
        self.price = price
        self.currency = currency
        self.notes = notes
        let now = Date()
        self.createdAt = now
        self.updatedAt = now
        self.pairsWith = pairsWith
    }
}

// MARK: - 便捷访问枚举
extension Clothing {
    var type: ClothingType {
        get { ClothingType(rawValue: typeRaw) ?? .other }
        set { typeRaw = newValue.rawValue }
    }
    var seasons: [Season] {
        get { seasonsRaw.compactMap { Season(rawValue: $0) } }
        set { seasonsRaw = newValue.map(\.rawValue) }
    }
    var thickness: Thickness {
        get { Thickness(rawValue: thicknessRaw) ?? .medium }
        set { thicknessRaw = newValue.rawValue }
    }
    var displayName: String {
        name.isEmpty ? "\(brand) \(type.rawValue)".trimmingCharacters(in: .whitespaces) : name
    }
}
