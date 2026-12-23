import Foundation
import SwiftUI

enum StickyNoteColor: String, Codable, CaseIterable, Identifiable {
    case sunshine
    case mint
    case sky
    case lavender
    case peach
    case rose

    var id: String { rawValue }

    var title: String {
        switch self {
        case .sunshine: return "Vàng nắng"
        case .mint: return "Xanh bạc hà"
        case .sky: return "Xanh trời"
        case .lavender: return "Tím oải hương"
        case .peach: return "Cam đào"
        case .rose: return "Hồng phấn"
        }
    }

    var backgroundColor: Color {
        switch self {
        case .sunshine: return Color(red: 1.00, green: 0.95, blue: 0.68)
        case .mint:     return Color(red: 0.78, green: 0.96, blue: 0.86)
        case .sky:      return Color(red: 0.78, green: 0.91, blue: 1.00)
        case .lavender: return Color(red: 0.88, green: 0.83, blue: 1.00)
        case .peach:    return Color(red: 1.00, green: 0.86, blue: 0.76)
        case .rose:     return Color(red: 1.00, green: 0.82, blue: 0.88)
        }
    }

    var accentColor: Color {
        switch self {
        case .sunshine: return Color(red: 0.76, green: 0.54, blue: 0.00)
        case .mint:     return Color(red: 0.05, green: 0.52, blue: 0.34)
        case .sky:      return Color(red: 0.06, green: 0.42, blue: 0.76)
        case .lavender: return Color(red: 0.42, green: 0.24, blue: 0.78)
        case .peach:    return Color(red: 0.80, green: 0.35, blue: 0.08)
        case .rose:     return Color(red: 0.78, green: 0.16, blue: 0.40)
        }
    }

    var inkColor: Color {
        Color(red: 0.14, green: 0.15, blue: 0.18)
    }
}

struct StickyNote: Identifiable, Codable, Equatable {
    var id: UUID
    var title: String
    var content: String
    var color: StickyNoteColor
    var isPinnedToWidget: Bool
    var pinOrder: Int
    var linkedTaskId: UUID?
    var createdAt: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        title: String = "",
        content: String,
        color: StickyNoteColor = .sunshine,
        isPinnedToWidget: Bool = true,
        pinOrder: Int = 0,
        linkedTaskId: UUID? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.content = content
        self.color = color
        self.isPinnedToWidget = isPinnedToWidget
        self.pinOrder = pinOrder
        self.linkedTaskId = linkedTaskId
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var displayTitle: String {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { return trimmed }
        let firstLine = content.split(separator: "\n").first.map(String.init) ?? ""
        return firstLine.isEmpty ? "Ghi chú nhanh" : String(firstLine.prefix(40))
    }
}
