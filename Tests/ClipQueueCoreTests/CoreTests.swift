import Foundation
import Testing
@testable import ClipQueueCore

@Test func historyKeepsNewestHundred() {
    var history = ClipHistory()
    for n in 1...150 { history.add("clip \(n)") }
    #expect(history.items.count == 100)
    #expect(history.items.first?.text == "clip 150")
    #expect(history.items.last?.text == "clip 51")
}

@Test func recopyingMovesEntryToTopWithoutDuplicating() {
    var history = ClipHistory()
    let first = history.add("a")
    history.add("b")
    let again = history.add("a")
    #expect(history.items.map(\.text) == ["a", "b"])
    #expect(again.id == first.id)
}

@Test func queuePastesInTheOrderItemsWereAdded() {
    var queue = PasteQueue()
    let clips = ["one", "two", "three"].map { ClipItem(text: $0) }
    clips.forEach { queue.append($0) }
    #expect(queue.order(of: clips[1].id) == 2)
    #expect(queue.next()?.text == "one")
    #expect(queue.remaining == 2)
    #expect(queue.isPasted(clips[0].id))
    #expect(queue.next()?.text == "two")
    #expect(queue.next()?.text == "three")
    #expect(queue.next() == nil)
    #expect(queue.isFinished)
}

@Test func togglingRemovesAndKeepsPosition() {
    var queue = PasteQueue()
    let clips = ["one", "two", "three"].map { ClipItem(text: $0) }
    clips.forEach { queue.toggle($0) }
    _ = queue.next()
    queue.toggle(clips[0])          // remove an already pasted item
    #expect(queue.upcoming?.text == "two")
    queue.toggle(clips[1])          // remove the upcoming item
    #expect(queue.upcoming?.text == "three")
    #expect(queue.remaining == 1)
}

@Test func appendingToFinishedQueueStartsANewOne() {
    var queue = PasteQueue()
    queue.append(ClipItem(text: "old"))
    _ = queue.next()
    queue.append(ClipItem(text: "new"))
    #expect(queue.items.map(\.text) == ["new"])
    #expect(queue.upcoming?.text == "new")
}

@Test func urlsAreRankedByCopiesPlusPastes() {
    var stats = URLStats()
    stats.record("https://a.example/page", event: .copy)
    stats.record("https://b.example", event: .copy)
    stats.record("https://b.example/", event: .paste)
    stats.record("  HTTPS://B.example  ", event: .paste)
    stats.record("not a url", event: .copy)
    stats.record("see https://a.example/page for details", event: .copy)
    let ranked = stats.ranked
    #expect(ranked.map(\.url) == ["https://b.example", "https://a.example/page"])
    #expect(ranked[0].copies == 1)
    #expect(ranked[0].pastes == 2)
    #expect(ranked[1].total == 1)
}

@Test func onlyWholeHTTPURLsCount() {
    #expect(URLStats.url(from: "https://example.com/a?b=1#c") == "https://example.com/a?b=1#c")
    #expect(URLStats.url(from: "mailto:me@example.com") == nil)
    #expect(URLStats.url(from: "file:///etc/hosts") == nil)
    #expect(URLStats.url(from: "example.com") == nil)
    #expect(URLStats.url(from: "") == nil)
}

@Test func storageRoundTrips() throws {
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: dir) }
    let storage = Storage(directory: dir)
    var history = ClipHistory()
    history.add("hello")
    try storage.save(history, to: "history.json")
    #expect(storage.load(ClipHistory.self, from: "history.json") == history)
    #expect(storage.load(ClipHistory.self, from: "missing.json") == nil)
}
