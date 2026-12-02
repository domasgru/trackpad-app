import AppKit
@testable import LauncherCore
import Testing
@testable import LauncherUI

/// A borderless window that is never ordered in, which counts the cancel commands it is handed.
final class CancelCountingWindow: NSWindow {
    private(set) var cancels = 0
    override var canBecomeKey: Bool { true }
    override func cancelOperation(_ sender: Any?) { cancels += 1 }
}

/// A `SplitPaddingControl` built and rendered the way SwiftUI does it, inside a window that is never ordered in. Its
/// text closure answers through the real typed-text rule.
@MainActor
final class SplitPaddingBench {
    let window: CancelCountingWindow
    private(set) var view: SplitPaddingView!
    private(set) var padding: SplitPadding
    private(set) var sentTexts: [String] = []
    private(set) var picks: [SplitPadding] = []

    init(padding: Int = 0) {
        _ = NSApplication.shared
        self.padding = SplitPadding(padding)
        window = CancelCountingWindow(
            contentRect: NSRect(x: 0, y: 0, width: 300, height: 100), styleMask: .borderless, backing: .buffered,
            defer: true)
        window.isReleasedWhenClosed = false
        window.appearance = NSAppearance(named: .aqua)
        view = control.makeView()
        window.contentView = NSView(frame: NSRect(x: 0, y: 0, width: 300, height: 100))
        window.contentView?.addSubview(view)
        window.makeKey()
        layOut()
    }

    private var control: SplitPaddingControl {
        SplitPaddingControl(
            padding: padding,
            typed: { [unowned self] text in
                sentTexts.append(text)
                padding = SplitPadding(text: text) ?? padding
                return padding
            },
            pick: { [unowned self] picked in
                picks.append(picked)
                padding = picked
            })
    }

    func render(_ padding: Int? = nil) {
        if let padding { self.padding = SplitPadding(padding) }
        control.update(view)
        layOut()
    }

    func layOut() {
        view.setFrameSize(view.intrinsicContentSize)
        view.layoutSubtreeIfNeeded()
    }

    var field: NSTextField { view.field }
    var fieldText: String { field.stringValue }

    /// The field focused, holding `text` as typed and not yet sent.
    func type(_ text: String) {
        window.makeFirstResponder(field)
        field.currentEditor()?.string = text
    }

    func pressReturn() {
        (field.currentEditor() as? NSTextView)?.doCommand(by: #selector(NSResponder.insertNewline(_:)))
    }

    func moveFocusAway() { window.makeFirstResponder(nil) }

    func openMenu() throws -> NSMenu {
        let menu = try #require(view.menuButton.menu)
        menu.delegate?.menuNeedsUpdate?(menu)
        return menu
    }

    func resignKey() {
        NotificationCenter.default.post(name: NSWindow.didResignKeyNotification, object: window)
    }

    func terminate() {
        NotificationCenter.default.post(name: NSApplication.willTerminateNotification, object: NSApp)
    }

    func pressEscape() {
        (field.currentEditor() as? NSTextView)?.doCommand(by: #selector(NSResponder.cancelOperation(_:)))
    }

    func pick(_ title: String) throws {
        let menu = try openMenu()
        let item = try #require(menu.items.first { $0.title == title })
        _ = item.target?.perform(item.action, with: item)
    }
}
