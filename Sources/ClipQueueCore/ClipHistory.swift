import Foundation

/// One captured clipboard entry.
public struct ClipItem: Codable, Identifiable, Equatable {
    public var id: UUID
    public var text: String
    public var date: Date
    public var app: String?

    public init(id: UUID = UUID(), text: String, date: Date = Date(), app: String? = nil) {
        self.id = id
        self.text = text
        self.date = date
        self.app = app
    }
}

/// A bounded, newest-first buffer of clipboard entries.
public struct ClipHistory: Codable, Equatable {
    public static let defaultLimit = 100

    public private(set) var items: [ClipItem] = []
    public var limit: Int

    public init(limit: Int = ClipHistory.defaultLimit) {
        self.limit = limit
    }

    /// Adds a copy to the top. Copying text that is already in the buffer moves
    /// that entry to the top (keeping its id) instead of creating a duplicate.
    @discardableResult
    public mutating func add(_ text: String, app: String? = nil, date: Date = Date()) -> ClipItem {
        var item: ClipItem
        if let index = items.firstIndex(where: { $0.text == text }) {
            item = items.remove(at: index)
            item.date = date
            item.app = app ?? item.app
        } else {
            item = ClipItem(text: text, date: date, app: app)
        }
        items.insert(item, at: 0)
        if items.count > limit {
            items.removeLast(items.count - limit)
        }
        return item
    }

    public mutating func remove(id: UUID) {
        items.removeAll { $0.id == id }
    }

    public mutating func clear() {
        items.removeAll()
    }
}
