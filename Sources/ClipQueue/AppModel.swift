import AppKit
import ClipQueueCore
import ServiceManagement

/// App state shared by the menubar item, the shortcuts and the popover.
final class AppModel: ObservableObject {
    @Published private(set) var history: ClipHistory
    @Published private(set) var urls: URLStats
    @Published private(set) var queue = PasteQueue()
    /// While on, every new copy is added to the end of the queue.
    @Published var collecting = false
    @Published private(set) var canPaste = Clipboard.canSendKeys
    @Published private(set) var launchesAtLogin = SMAppService.mainApp.status == .enabled

    // View state. It lives here rather than in @State because the @State macro
    // only compiles with full Xcode, and this project builds with the command line tools.
    @Published var tab = ContentView.Tab.history
    @Published var search = ""
    @Published private(set) var hovered: String?

    let clipboard = Clipboard()
    private let storage = Storage.applicationSupport

    /// Asked to hide the popover and hand focus back before a paste.
    var dismissPopover: (() -> Void)?

    init() {
        var saved = storage.load(ClipHistory.self, from: "history.json") ?? ClipHistory()
        saved.limit = ClipHistory.defaultLimit
        history = saved
        urls = storage.load(URLStats.self, from: "urls.json") ?? URLStats()

        clipboard.onCopy = { [weak self] text, app in self?.didCopy(text, app: app) }
        clipboard.onUserPaste = { [weak self] text in self?.countPaste(text) }
        clipboard.start()
    }

    // MARK: Recording

    private func didCopy(_ text: String, app: String?) {
        let item = history.add(text, app: app)
        if collecting { queue.append(item) }
        if urls.record(text, event: .copy) != nil { saveURLs() }
        saveHistory()
    }

    private func countPaste(_ text: String) {
        if urls.record(text, event: .paste) != nil { saveURLs() }
    }

    // MARK: Queue

    func toggleQueued(_ item: ClipItem) {
        queue.toggle(item)
    }

    func toggleCollecting() {
        collecting.toggle()
        if collecting { queue.clear() }
    }

    func clearQueue() {
        queue.clear()
        collecting = false
    }

    func restartQueue() {
        queue.restart()
    }

    /// Pastes the next queued clip into the frontmost app.
    func pasteNext() {
        collecting = false
        guard let item = queue.next() else {
            NSSound.beep()
            return
        }
        send(item.text)
        if queue.isFinished { queue.clear() }
    }

    // MARK: Single items

    /// Pastes one clip into the app that was in front before the popover opened.
    func pasteNow(_ text: String) {
        dismissPopover?()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { self.send(text) }
    }

    func copy(_ text: String) {
        clipboard.write(text)
        if urls.record(text, event: .copy) != nil { saveURLs() }
        let item = history.add(text)
        if collecting { queue.append(item) }
        saveHistory()
    }

    private func send(_ text: String) {
        refreshPermission()
        if clipboard.paste(text) {
            countPaste(text)
        } else {
            // No permission to press ⌘V: the clip is on the clipboard for a manual paste.
            NSSound.beep()
        }
    }

    func setHovered(_ key: String, _ inside: Bool) {
        if inside { hovered = key } else if hovered == key { hovered = nil }
    }

    // MARK: Housekeeping

    func delete(_ item: ClipItem) {
        history.remove(id: item.id)
        saveHistory()
    }

    func clearHistory() {
        history.clear()
        queue.clear()
        saveHistory()
    }

    func forget(url: String) {
        urls.remove(url)
        saveURLs()
    }

    func clearURLs() {
        urls.clear()
        saveURLs()
    }

    func refreshPermission() {
        canPaste = Clipboard.canSendKeys
        clipboard.installPasteMonitor()
    }

    func requestPermission() {
        Clipboard.requestKeyPermission()
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
        } catch {
            NSLog("ClipQueue: launch at login failed: \(error.localizedDescription)")
        }
        launchesAtLogin = SMAppService.mainApp.status == .enabled
    }

    private func saveHistory() {
        do { try storage.save(history, to: "history.json") } catch {
            NSLog("ClipQueue: could not save history: \(error.localizedDescription)")
        }
    }

    private func saveURLs() {
        do { try storage.save(urls, to: "urls.json") } catch {
            NSLog("ClipQueue: could not save URL counts: \(error.localizedDescription)")
        }
    }
}
