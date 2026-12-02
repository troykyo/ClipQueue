import Foundation

public struct URLStat: Codable, Identifiable, Equatable {
    public var url: String
    public var copies: Int
    public var pastes: Int
    public var lastUsed: Date

    public var id: String { url }
    public var total: Int { copies + pastes }
}

/// How often each URL has been copied and pasted. Kept separately from the
/// 100-item history so popularity survives entries scrolling out of the buffer.
public struct URLStats: Codable, Equatable {
    public enum Event { case copy, paste }

    public private(set) var stats: [String: URLStat] = [:]

    public init() {}

    /// Counts the event if the text is a URL. Returns the URL that was counted.
    @discardableResult
    public mutating func record(_ text: String, event: Event, date: Date = Date()) -> String? {
        guard let url = URLStats.url(from: text) else { return nil }
        var stat = stats[url] ?? URLStat(url: url, copies: 0, pastes: 0, lastUsed: date)
        switch event {
        case .copy: stat.copies += 1
        case .paste: stat.pastes += 1
        }
        stat.lastUsed = date
        stats[url] = stat
        return url
    }

    /// Most used first; ties go to the most recently used.
    public var ranked: [URLStat] {
        stats.values.sorted {
            if $0.total != $1.total { return $0.total > $1.total }
            if $0.lastUsed != $1.lastUsed { return $0.lastUsed > $1.lastUsed }
            return $0.url < $1.url
        }
    }

    public mutating func remove(_ url: String) {
        stats[url] = nil
    }

    public mutating func clear() {
        stats.removeAll()
    }

    /// The normalized URL if the whole clip is a single http(s) URL, otherwise nil.
    /// A paragraph that merely contains links is not counted.
    public static func url(from text: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed.count <= 2048,
              trimmed.rangeOfCharacter(from: .whitespacesAndNewlines) == nil,
              var parts = URLComponents(string: trimmed),
              let scheme = parts.scheme?.lowercased(), scheme == "http" || scheme == "https",
              let host = parts.host, !host.isEmpty
        else { return nil }
        parts.scheme = scheme
        parts.host = host.lowercased()
        if parts.path == "/" { parts.path = "" }
        return parts.string
    }
}
