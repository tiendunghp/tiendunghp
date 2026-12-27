import Foundation

struct SharedListItem: Identifiable, Codable, Equatable {
    var id: UUID
    var title: String
    var isChecked: Bool
    var assignee: String
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        title: String,
        isChecked: Bool = false,
        assignee: String = "",
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.isChecked = isChecked
        self.assignee = assignee
        self.updatedAt = updatedAt
    }
}

struct SharedList: Identifiable, Codable, Equatable {
    var id: UUID
    var title: String
    var emoji: String
    var members: [String]
    var items: [SharedListItem]
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        title: String,
        emoji: String = "🛒",
        members: [String] = ["Lê Tiến Dũng"],
        items: [SharedListItem] = [],
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.emoji = emoji
        self.members = members
        self.items = items
        self.updatedAt = updatedAt
    }

    var completedCount: Int {
        items.filter(\.isChecked).count
    }

    var progress: Double {
        guard !items.isEmpty else { return 0 }
        return Double(completedCount) / Double(items.count)
    }

    func shareableText() -> String {
        var lines: [String] = ["\(emoji) \(title) (\(completedCount)/\(items.count))"]
        for item in items {
            let mark = item.isChecked ? "☑" : "☐"
            let who = item.assignee.isEmpty ? "" : " — \(item.assignee)"
            lines.append("\(mark) \(item.title)\(who)")
        }
        return lines.joined(separator: "\n")
    }
}
