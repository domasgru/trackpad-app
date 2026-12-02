import AppKit
import LauncherCore
import SwiftUI

/// The Split screen padding row: the title at the leading edge, the padding control at the trailing one.
struct SplitPaddingRow: View {
    let launcher: Launcher

    var body: some View {
        HStack(spacing: 0) {
            Text(Copy.splitScreenPadding)
            Spacer(minLength: 12)
            SplitPaddingControl(
                padding: launcher.splitPadding,
                typed: { launcher.setSplitPadding(typed: $0) },
                pick: { launcher.setSplitPadding($0) })
        }
        .formRow(height: SettingsView.oneLineRowHeight)
    }
}

/// The padding in a bordered field, "pt", and the menu button, as one NSView laid out by its own frames.
/// - The field takes typed text, which has one way in: the field's edit ending, heard as the field's end-of-editing
///   notification. AppKit ends it on Return and when focus moves to another control; the control ends it itself when its menu is about to open, when its window stops being
///   key and when the app is about to end.
/// - A render writes the field only when the padding differs from the one the control last showed, so a render for an
///   unrelated reason never wipes typed text.
struct SplitPaddingControl: NSViewRepresentable {
    let padding: SplitPadding
    /// Takes the field's text; answers the padding in force.
    let typed: (String) -> SplitPadding
    let pick: (SplitPadding) -> Void

    func makeNSView(context: Context) -> SplitPaddingView { makeView() }

    func updateNSView(_ view: SplitPaddingView, context: Context) { update(view) }

    func makeView() -> SplitPaddingView {
        let view = SplitPaddingView(padding: padding)
        update(view)
        return view
    }

    func update(_ view: SplitPaddingView) {
        view.typed = typed
        view.pick = pick
        view.render(padding)
    }

    func sizeThatFits(_ proposal: ProposedViewSize, nsView view: SplitPaddingView, context: Context) -> CGSize? {
        view.intrinsicContentSize
    }
}

final class SplitPaddingView: NSView, NSTextFieldDelegate, NSMenuDelegate {
    static let fieldWidth: CGFloat = 44
    /// From the field's trailing edge to the "pt" text.
    static let gapBeforeUnit: CGFloat = 6
    /// From the "pt" text to the badge.
    static let gapAfterUnit: CGFloat = 12
    /// A label's frame keeps this much clear around its text; each gap is measured from the text itself.
    static let labelInset: CGFloat = 2
    static let font = NSFont.systemFont(ofSize: 13, weight: .medium)

    let field = NSTextField(frame: .zero)
    let unit = NSTextField(labelWithString: Copy.pointsUnit)
    let menuButton = CircleMenuButton(
        image: PaddingBadge.image, label: Copy.splitScreenPadding)
    var typed: (String) -> SplitPadding = { _ in .zero }
    var pick: (SplitPadding) -> Void = { _ in }
    /// The padding the field last showed, as the field's text.
    private var shown: SplitPadding

    init(padding: SplitPadding) {
        shown = padding
        super.init(frame: .zero)
        field.isBezeled = true
        field.bezelStyle = .squareBezel
        field.drawsBackground = true
        field.isEditable = true
        field.isSelectable = true
        field.controlSize = .regular
        field.alignment = .right
        field.font = Self.font
        field.textColor = .labelColor
        field.cell?.usesSingleLineMode = true
        field.cell?.isScrollable = true
        field.stringValue = String(padding.points)
        field.delegate = self
        field.setAccessibilityLabel(Copy.splitScreenPadding)
        unit.font = Self.font
        unit.textColor = .labelColor
        unit.isEditable = false
        unit.isBezeled = false
        unit.sizeToFit()

        let menu = menuButton.menu
        menu?.delegate = self
        for choice in SplitPaddingChoice.allCases {
            let item = NSMenuItem(
                title: Copy.splitPaddingTitle(choice), action: #selector(picked(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = choice
            menu?.addItem(item)
        }
        for subview in [field, unit, menuButton] { addSubview(subview) }
        NotificationCenter.default.addObserver(
            self, selector: #selector(editEnded), name: NSControl.textDidEndEditingNotification, object: field)
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

    // MARK: Layout

    private var lineHeight: CGFloat { max(field.intrinsicContentSize.height, CircleSymbol.side) }
    private var unitX: CGFloat { Self.fieldWidth + Self.gapBeforeUnit - Self.labelInset }
    private var buttonX: CGFloat { unitX + unit.frame.width - Self.labelInset + Self.gapAfterUnit }

    override var intrinsicContentSize: NSSize {
        NSSize(width: buttonX + CircleSymbol.side, height: lineHeight)
    }

    override func layout() {
        super.layout()
        let height = bounds.height
        let fieldHeight = field.intrinsicContentSize.height
        field.frame = NSRect(
            x: 0, y: ((height - fieldHeight) / 2).rounded(), width: Self.fieldWidth, height: fieldHeight)
        unit.frame.origin = NSPoint(x: unitX, y: ((height - unit.frame.height) / 2).rounded())
        let side = CircleSymbol.side
        menuButton.frame = NSRect(x: buttonX, y: ((height - side) / 2).rounded(), width: side, height: side)
    }

    // MARK: Showing

    /// Writes the field when `padding` is not the one last shown.
    func render(_ padding: SplitPadding) {
        guard padding != shown else { return }
        show(padding)
    }

    private func show(_ padding: SplitPadding) {
        shown = padding
        field.stringValue = String(padding.points)
    }

    // MARK: Typed text

    /// Sends the field's text when it differs from the number shown, and shows the answer.
    private func commit(editor: NSText? = nil) {
        let text = (editor ?? field.currentEditor())?.string ?? field.stringValue
        guard text != String(shown.points) else { return }
        show(typed(text))
    }

    /// The notification carries the field editor, which holds the text even where the field has not yet taken it over.
    @objc private func editEnded(_ notification: Notification) {
        commit(editor: notification.userInfo?["NSFieldEditor"] as? NSText)
    }

    /// Escape in the field editor: the text is sent, then the window gets the command, which closes it.
    func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
        guard selector == #selector(NSResponder.cancelOperation(_:)) else { return false }
        endEditing()
        window?.cancelOperation(control)
        return true
    }

    private func endEditing() {
        if field.currentEditor() != nil { window?.makeFirstResponder(nil) }
        commit()
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        let center = NotificationCenter.default
        center.removeObserver(self, name: NSWindow.didResignKeyNotification, object: nil)
        center.removeObserver(self, name: NSApplication.willTerminateNotification, object: nil)
        guard let window else { return }
        center.addObserver(
            self, selector: #selector(windowResignedKey), name: NSWindow.didResignKeyNotification, object: window)
        center.addObserver(
            self, selector: #selector(appWillTerminate), name: NSApplication.willTerminateNotification, object: nil)
    }

    @objc private func windowResignedKey(_ notification: Notification) { endEditing() }

    @objc private func appWillTerminate(_ notification: Notification) { endEditing() }

    // MARK: Menu

    /// Ends any edit first, so the ticks follow what was typed. The button never selects an item, so the menu opens
    /// with its first item over the button.
    func menuNeedsUpdate(_ menu: NSMenu) {
        endEditing()
        let current = shown.choice
        for item in menu.items { item.state = (item.representedObject as? SplitPaddingChoice) == current ? .on : .off }
    }

    @objc private func picked(_ item: NSMenuItem) {
        guard let choice = item.representedObject as? SplitPaddingChoice else { return }
        let padding = choice.padding
        show(padding)
        pick(padding)
    }
}

/// The menu button's picture: the badge the pickers carry, a 20 pt circle in the plus and minus buttons' fill with the
/// chevrons in the label colour.
enum PaddingBadge {
    static let image: NSImage = {
        let side = CircleSymbol.side
        let configuration = NSImage.SymbolConfiguration(pointSize: 10, weight: .bold)
        let chevrons = NSImage(systemSymbolName: "chevron.up.chevron.down", accessibilityDescription: nil)?
            .withSymbolConfiguration(configuration)
        return NSImage(size: NSSize(width: side, height: side), flipped: false) { rect in
            NSColor.secondarySystemFill.setFill()
            NSBezierPath(ovalIn: rect).fill()
            guard let chevrons else { return true }
            // A palette colour would draw the symbol fainter than the label colour; this fills the shape with it.
            let size = chevrons.size
            let target = NSRect(
                x: rect.midX - size.width / 2, y: rect.midY - size.height / 2, width: size.width, height: size.height)
            NSGraphicsContext.current?.cgContext.beginTransparencyLayer(auxiliaryInfo: nil)
            chevrons.draw(in: target)
            NSColor.labelColor.setFill()
            target.fill(using: .sourceIn)
            NSGraphicsContext.current?.cgContext.endTransparencyLayer()
            return true
        }
    }()
}
