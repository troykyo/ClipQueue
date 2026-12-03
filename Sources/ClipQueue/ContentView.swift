import AppKit
import ClipQueueCore
import SwiftUI

struct ContentView: View {
    @ObservedObject var model: AppModel

    enum Tab: String, CaseIterable {
        case history = "History"
        case queue = "Queue"
        case urls = "Top URLs"

        /// Each view has its own colour so it is obvious which one is showing.
        var tint: Color {
            switch self {
            case .history: return .blue
            case .queue: return .orange
            case .urls: return .green
            }
        }

        var symbol: String {
            switch self {
            case .history: return "clock.arrow.circlepath"
            case .queue: return "list.number"
            case .urls: return "link"
            }
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            Picker("View", selection: $model.tab) {
                ForEach(Tab.allCases, id: \.self) { tab in
                    Text(label(for: tab)).tag(tab)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .padding(10)

            HStack(spacing: 6) {
                Image(systemName: model.tab.symbol)
                Text(model.tab.rawValue)
                Spacer()
            }
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(model.tab.tint)

            if !model.canPaste { PermissionBanner(model: model) }

            Group {
                switch model.tab {
                case .history: HistoryView(model: model, search: $model.search)
                case .queue: QueueView(model: model)
                case .urls: URLsView(model: model)
                }
            }
            .padding(.top, 8)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(model.tab.tint.opacity(0.08))

            Divider()
            Footer(model: model)
        }
        .frame(width: 400, height: 540)
    }

    private func label(for tab: Tab) -> String {
        tab == .queue && !model.queue.isEmpty ? "Queue (\(model.queue.remaining))" : tab.rawValue
    }
}

// MARK: - History

private struct HistoryView: View {
    @ObservedObject var model: AppModel
    @Binding var search: String

    private var items: [ClipItem] {
        let all = model.history.items
        guard !search.isEmpty else { return all }
        return all.filter { $0.text.localizedCaseInsensitiveContains(search) }
    }

    var body: some View {
        VStack(spacing: 0) {
            TextField("Search \(model.history.items.count) clips", text: $search)
                .textFieldStyle(.roundedBorder)
                .padding(.horizontal, 10)
                .padding(.bottom, 8)

            if items.isEmpty {
                EmptyState(symbol: "doc.on.clipboard",
                           title: search.isEmpty ? "Nothing copied yet" : "No matches",
                           detail: search.isEmpty ? "Copy something and it shows up here." : "")
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(items) { item in
                            ClipRow(model: model, item: item)
                            Divider().padding(.leading, 40)
                        }
                    }
                }
            }
        }
    }
}

private struct ClipRow: View {
    @ObservedObject var model: AppModel
    let item: ClipItem
    private var hovering: Bool { model.hovered == item.id.uuidString }

    var body: some View {
        let order = model.queue.order(of: item.id)
        HStack(spacing: 10) {
            OrderBadge(order: order, pasted: model.queue.isPasted(item.id))
            VStack(alignment: .leading, spacing: 2) {
                Text(item.text.trimmingCharacters(in: .whitespacesAndNewlines))
                    .lineLimit(2)
                    .font(.system(size: 12))
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(meta)
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
            }
            if hovering {
                IconButton(symbol: "arrow.turn.down.left", help: "Paste now") { model.pasteNow(item.text) }
                IconButton(symbol: "doc.on.doc", help: "Copy") { model.copy(item.text) }
                IconButton(symbol: "trash", help: "Delete") { model.delete(item) }
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(order != nil ? Color.accentColor.opacity(0.12)
                    : hovering ? Color.primary.opacity(0.06) : .clear)
        .contentShape(Rectangle())
        .onTapGesture { model.toggleQueued(item) }
        .onHover { model.setHovered(item.id.uuidString, $0) }
        .help(order == nil ? "Click to add to the paste queue" : "Click to remove from the queue")
    }

    private var meta: String {
        let time = item.date.formatted(.relative(presentation: .named))
        return [item.app, time].compactMap { $0 }.joined(separator: " · ")
    }
}

private struct OrderBadge: View {
    let order: Int?
    let pasted: Bool

    var body: some View {
        ZStack {
            if let order {
                Circle().fill(pasted ? Color.secondary.opacity(0.4) : Color.accentColor)
                Text("\(order)").font(.system(size: 10, weight: .bold)).foregroundStyle(.white)
            } else {
                Circle().strokeBorder(Color.secondary.opacity(0.4), lineWidth: 1)
            }
        }
        .frame(width: 20, height: 20)
    }
}

// MARK: - Queue

private struct QueueView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        VStack(spacing: 0) {
            Toggle(isOn: Binding(get: { model.collecting },
                                 set: { _ in model.toggleCollecting() })) {
                VStack(alignment: .leading, spacing: 1) {
                    Text("Queue everything I copy")
                    Text("⌃⌘C toggles this. Then ⌃⌘V pastes each clip in the order you copied it.")
                        .font(.system(size: 10)).foregroundStyle(.secondary)
                }
            }
            .toggleStyle(.switch)
            .padding(.horizontal, 10)
            .padding(.bottom, 8)
            Divider()

            if model.queue.isEmpty {
                EmptyState(symbol: "list.number",
                           title: "Queue is empty",
                           detail: "Click clips in History in the order you want them, or turn on the switch above and start copying.")
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(Array(model.queue.items.enumerated()), id: \.element.id) { index, item in
                            let pasted = index < model.queue.position
                            HStack(spacing: 10) {
                                OrderBadge(order: index + 1, pasted: pasted)
                                Text(item.text.trimmingCharacters(in: .whitespacesAndNewlines))
                                    .lineLimit(2)
                                    .font(.system(size: 12))
                                    .strikethrough(pasted)
                                    .foregroundStyle(pasted ? .secondary : .primary)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                if index == model.queue.position {
                                    Text("next").font(.system(size: 10, weight: .semibold))
                                        .foregroundStyle(Color.accentColor)
                                }
                                IconButton(symbol: "xmark", help: "Remove from queue") { model.toggleQueued(item) }
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            Divider().padding(.leading, 40)
                        }
                    }
                }
                Divider()
                HStack {
                    Text("\(model.queue.remaining) of \(model.queue.items.count) left")
                        .font(.system(size: 11)).foregroundStyle(.secondary)
                    Spacer()
                    Button("Start Over") { model.restartQueue() }.disabled(model.queue.position == 0)
                    Button("Clear") { model.clearQueue() }
                }
                .padding(10)
            }
        }
    }
}

// MARK: - URLs

private struct URLsView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        let ranked = model.urls.ranked
        if ranked.isEmpty {
            EmptyState(symbol: "link",
                       title: "No URLs yet",
                       detail: "Links you copy and paste are counted here, most used first.")
        } else {
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(Array(ranked.enumerated()), id: \.element.id) { index, stat in
                        URLRow(model: model, rank: index + 1, stat: stat)
                        Divider().padding(.leading, 40)
                    }
                }
            }
        }
    }
}

private struct URLRow: View {
    @ObservedObject var model: AppModel
    let rank: Int
    let stat: URLStat
    private var hovering: Bool { model.hovered == stat.url }

    var body: some View {
        HStack(spacing: 10) {
            Text("\(rank)")
                .font(.system(size: 11, weight: .semibold).monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 20)
            VStack(alignment: .leading, spacing: 2) {
                Text(stat.url)
                    .lineLimit(1).truncationMode(.middle)
                    .font(.system(size: 12))
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text("\(stat.copies) copied · \(stat.pastes) pasted")
                    .font(.system(size: 10)).foregroundStyle(.secondary)
            }
            if hovering {
                IconButton(symbol: "arrow.turn.down.left", help: "Paste now") { model.pasteNow(stat.url) }
                IconButton(symbol: "safari", help: "Open in browser") {
                    if let url = URL(string: stat.url) { NSWorkspace.shared.open(url) }
                }
                IconButton(symbol: "trash", help: "Forget this URL") { model.forget(url: stat.url) }
            } else {
                Text("\(stat.total)×")
                    .font(.system(size: 12, weight: .semibold).monospacedDigit())
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(hovering ? Color.primary.opacity(0.06) : .clear)
        .contentShape(Rectangle())
        .onTapGesture { model.copy(stat.url) }
        .onHover { model.setHovered(stat.url, $0) }
        .help("Click to copy")
    }
}

// MARK: - Shared pieces

private struct PermissionBanner: View {
    @ObservedObject var model: AppModel

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.yellow)
            Text("ClipQueue needs Accessibility access to paste for you. Until then it only puts clips on the clipboard.")
                .font(.system(size: 11))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Button("Allow…") {
                model.requestPermission()
                if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
                    NSWorkspace.shared.open(url)
                }
            }
        }
        .padding(8)
        .background(Color.yellow.opacity(0.12))
    }
}

private struct Footer: View {
    @ObservedObject var model: AppModel

    var body: some View {
        HStack(spacing: 8) {
            Text(status).font(.system(size: 11)).foregroundStyle(.secondary).lineLimit(1)
            Spacer()
            Menu {
                Toggle("Launch at Login", isOn: Binding(get: { model.launchesAtLogin },
                                                        set: { model.setLaunchAtLogin($0) }))
                Divider()
                Button("Clear History") { model.clearHistory() }
                Button("Clear URL Counts") { model.clearURLs() }
                Divider()
                Button("Quit ClipQueue") { NSApp.terminate(nil) }
            } label: {
                Image(systemName: "gearshape")
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
    }

    private var status: String {
        if model.collecting { return "Queueing copies · ⌃⌘V pastes next" }
        if !model.queue.isEmpty { return "⌃⌘V pastes next · \(model.queue.remaining) left" }
        return "⇧⌘V opens · click clips to queue them"
    }
}

private struct IconButton: View {
    let symbol: String
    let help: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol).frame(width: 20, height: 20)
        }
        .buttonStyle(.borderless)
        .help(help)
        .accessibilityLabel(help)
    }
}

private struct EmptyState: View {
    let symbol: String
    let title: String
    let detail: String

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: symbol).font(.system(size: 28)).foregroundStyle(.tertiary)
            Text(title).font(.system(size: 13, weight: .medium))
            if !detail.isEmpty {
                Text(detail).font(.system(size: 11)).foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(30)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
