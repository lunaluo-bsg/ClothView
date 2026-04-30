import Foundation
import SwiftData

// MARK: - 场合 (一套搭配适用的场合)
enum Occasion: String, Codable, CaseIterable, Identifiable {
    case daily   = "日常"
    case work    = "通勤"
    case date    = "约会"
    case party   = "派对"
    case sport   = "运动"
    case travel  = "旅行"
    case formal  = "正式"
    case home    = "居家"
    var id: String { rawValue }
}

// MARK: - 整套搭配
@Model
final class Outfit {
    var name: String
    var occasionRaw: String
    var seasonsRaw: [String]
    var notes: String
    var rating: Int                 // 喜欢程度 0-5
    var coverFileName: String?      // 整套封面图（可选，否则用第一件衣服图）
    var lastWornAt: Date?           // 上次穿着日期，用于"利用率"

    var createdAt: Date
    var updatedAt: Date

    /// 这套搭配包含的衣服。CloudKit 要求关系可空 / 有默认值。
    @Relationship var items: [Clothing] = []

    init(
        name: String = "",
        occasion: Occasion = .daily,
        seasons: [Season] = [.allSeason],
        notes: String = "",
        rating: Int = 3,
        coverFileName: String? = nil,
        items: [Clothing] = []
    ) {
        self.name = name
        self.occasionRaw = occasion.rawValue
        self.seasonsRaw = seasons.map(\.rawValue)
        self.notes = notes
        self.rating = rating
        self.coverFileName = coverFileName
        let now = Date()
        self.createdAt = now
        self.updatedAt = now
        self.items = items
    }
}

extension Outfit {
    var occasion: Occasion {
        get { Occasion(rawValue: occasionRaw) ?? .daily }
        set { occasionRaw = newValue.rawValue }
    }
    var seasons: [Season] {
        get { seasonsRaw.compactMap { Season(rawValue: $0) } }
        set { seasonsRaw = newValue.map(\.rawValue) }
    }
    var displayName: String {
        name.isEmpty ? "\(occasion.rawValue)穿搭" : name
    }
    /// 取封面图：优先 coverFileName，否则用第一件 item 的图
    var coverImageFileName: String? {
        if let c = coverFileName, !c.isEmpty { return c }
        return items.first?.imageFileName
    }
}
