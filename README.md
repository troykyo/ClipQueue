# ClipQueue

A macOS menubar clipboard manager with sequential paste: queue up several clips, then paste them back one at a time in order.

- **History** – the last 100 things you copied, searchable, saved across restarts.
- **Paste queue** – click clips in the order you want them (they get numbered), or switch on "Queue everything I copy" and just copy. Each press of ⌃⌘V pastes the next one.
- **Top URLs** – every link you copy or paste is counted; the list is sorted by how often you use each one.

## Build and run

Written for and tested on macOS 27.2.1. The package allows macOS 13 or later, but older versions are untested. Needs the Swift toolchain (Xcode or the Command Line Tools).

```bash
./Scripts/install.sh
```

This builds the app, copies it to `/Applications/ClipQueue.app` and starts it. Turn on **Launch at Login** from the gear menu to keep it running. (`./Scripts/build-app.sh` only builds `build/ClipQueue.app`.)

On first launch macOS asks for **Accessibility** access (System Settings → Privacy & Security → Accessibility). ClipQueue needs it to press ⌘V for you and to count your own ⌘V presses. Without it, history still records and clips are placed on the clipboard for you to paste by hand. If ClipQueue is not in that list, press **+** and choose `/Applications/ClipQueue.app`. The app is ad-hoc signed, so the permission has to be given again after each rebuild.

## Shortcuts

| Shortcut | Action |
| --- | --- |
| ⇧⌘V | Open or close the ClipQueue popover |
| ⌃⌘C | Start or stop queueing everything you copy (starting empties the queue) |
| ⌃⌘V | Paste the next clip in the queue |

The menubar icon shows how many clips are left in the queue, or ● while it is collecting copies.

## Details

- Text only; images and files are ignored.
- Copying something already in history moves it to the top instead of duplicating it.
- A clip counts as a URL when the whole clip is one `http(s)` link. Pastes are counted when ClipQueue pastes for you or when you press ⌘V with a link on the clipboard (pastes via a menu or right-click are not seen).
- Clips marked concealed or transient by password managers are not recorded.
- Data is stored unencrypted in `~/Library/Application Support/ClipQueue/` (`history.json`, `urls.json`), readable only by your user.

## Development

```bash
swift test
```

`Sources/ClipQueueCore` holds the history buffer, paste queue and URL counting (no UI, unit tested). `Sources/ClipQueue` is the AppKit/SwiftUI menubar app.

## How it was made

Written with Claude, Anthropic's AI coding tool, for macOS 27.2.1.

## License

MIT. See [LICENSE](LICENSE).
