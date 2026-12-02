import Foundation

/// An ordered list of clips that are pasted one at a time, first in, first out.
public struct PasteQueue: Equatable {
    public private(set) var items: [ClipItem] = []
    /// Index of the next item to paste.
    public private(set) var position = 0

    public init() {}

    public var isEmpty: Bool { items.isEmpty }
    public var remaining: Int { items.count - position }
    public var isFinished: Bool { !items.isEmpty && position >= items.count }
    public var upcoming: ClipItem? { position < items.count ? items[position] : nil }

    /// 1-based place of a clip in the queue, or nil if it isn't queued.
    public func order(of id: UUID) -> Int? {
        items.firstIndex { $0.id == id }.map { $0 + 1 }
    }

    public func isPasted(_ id: UUID) -> Bool {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return false }
        return index < position
    }

    public mutating func append(_ item: ClipItem) {
        // A finished queue starts over rather than growing a pasted tail.
        if isFinished { clear() }
        guard !items.contains(where: { $0.id == item.id }) else { return }
        items.append(item)
    }

    /// Adds the clip to the end of the queue, or takes it out if it is already there.
    public mutating func toggle(_ item: ClipItem) {
        if let index = items.firstIndex(where: { $0.id == item.id }) {
            items.remove(at: index)
            if index < position { position -= 1 }
        } else {
            append(item)
        }
    }

    /// Returns the next clip and moves past it.
    public mutating func next() -> ClipItem? {
        guard let item = upcoming else { return nil }
        position += 1
        return item
    }

    public mutating func restart() {
        position = 0
    }

    public mutating func clear() {
        items.removeAll()
        position = 0
    }
}
