import AppKit
import Carbon.HIToolbox
import Combine
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let model = AppModel()
    private let hotKeys = HotKeys()
    private let popover = NSPopover()
    private var statusItem: NSStatusItem!
    private var previousApp: NSRunningApplication?
    private var subscriptions: Set<AnyCancellable> = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.image = NSImage(systemSymbolName: "list.clipboard",
                                           accessibilityDescription: "ClipQueue")
        statusItem.button?.imagePosition = .imageLeading
        statusItem.button?.target = self
        statusItem.button?.action = #selector(togglePopover)

        popover.behavior = .transient
        popover.contentSize = NSSize(width: 400, height: 540)
        popover.contentViewController = NSHostingController(rootView: ContentView(model: model))

        model.dismissPopover = { [weak self] in self?.closePopover(restoreFocus: true) }

        // Show queue progress next to the icon.
        model.$queue.combineLatest(model.$collecting)
            .receive(on: RunLoop.main)
            .sink { [weak self] queue, collecting in
                let title = queue.isEmpty ? (collecting ? "●" : "") : "\(queue.remaining)"
                self?.statusItem.button?.title = title
            }
            .store(in: &subscriptions)

        hotKeys.register(keyCode: kVK_ANSI_V, modifiers: cmdKey | shiftKey) { [weak self] in
            self?.togglePopover()
        }
        hotKeys.register(keyCode: kVK_ANSI_V, modifiers: cmdKey | controlKey) { [weak self] in
            self?.model.pasteNext()
        }
        hotKeys.register(keyCode: kVK_ANSI_C, modifiers: cmdKey | controlKey) { [weak self] in
            self?.model.toggleCollecting()
        }

        if !Clipboard.canSendKeys { model.requestPermission() }
    }

    @objc private func togglePopover() {
        if popover.isShown {
            closePopover(restoreFocus: true)
        } else if let button = statusItem.button {
            previousApp = NSWorkspace.shared.frontmostApplication
            model.refreshPermission()
            NSApp.activate(ignoringOtherApps: true)
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
        }
    }

    private func closePopover(restoreFocus: Bool) {
        popover.performClose(nil)
        if restoreFocus, let previousApp, previousApp != .current {
            previousApp.activate()
        }
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
