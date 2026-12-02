import AppKit
@testable import LauncherCore
import Testing
@testable import LauncherUI

@MainActor @Suite struct SplitPaddingControlTests {
    private func drawn(_ view: NSView) throws -> NSBitmapImageRep {
        view.appearance = NSAppearance(named: .aqua)
        let rep = try #require(
            NSBitmapImageRep(
                bitmapDataPlanes: nil, pixelsWide: Int(view.bounds.width) * 2, pixelsHigh: Int(view.bounds.height) * 2,
                bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                bytesPerRow: 0, bitsPerPixel: 0))
        rep.size = view.bounds.size
        view.cacheDisplay(in: view.bounds, to: rep)
        return rep
    }

    private func colour(in rep: NSBitmapImageRep, atPoint x: CGFloat, _ y: CGFloat) throws -> NSColor {
        try #require(rep.colorAt(x: Int(x * 2), y: Int(y * 2))?.usingColorSpace(.sRGB))
    }

    /// The first painted column's start and the last one's end, in points, between `from` and `to`.
    private func paintedColumns(_ rep: NSBitmapImageRep, from: CGFloat, to: CGFloat) -> (first: CGFloat, last: CGFloat)? {
        var painted: [Int] = []
        for column in Int(from * 2)..<Int(to * 2) {
            for row in 0..<rep.pixelsHigh where (rep.colorAt(x: column, y: row)?.alphaComponent ?? 0) > 0.03 {
                painted.append(column)
                break
            }
        }
        guard let first = painted.first, let last = painted.last else { return nil }
        return (CGFloat(first) / 2, CGFloat(last + 1) / 2)
    }

    @Test func theControlLaysOutTheFieldTheUnitAndTheMenuButton() throws {
        let bench = SplitPaddingBench()
        let view = bench.view!
        #expect(bench.fieldText == "0")
        #expect(bench.field.isEditable)
        #expect(bench.field.isBezeled)
        #expect(bench.field.alignment == .right)
        #expect(bench.field.frame.width == 44)
        #expect(view.unit.stringValue == "pt")
        #expect(!view.unit.isEditable)
        #expect(!view.unit.isBezeled)
        #expect(view.unit.frame.minX > bench.field.frame.maxX - 2)
        #expect(view.menuButton.frame.size == CGSize(width: 20, height: 20))
        #expect(view.menuButton.frame.maxX == view.bounds.maxX)
        #expect(bench.field.accessibilityLabel() == Copy.splitScreenPadding)
        #expect(view.menuButton.accessibilityLabel() == Copy.splitScreenPadding)

        let rep = try drawn(view)
        let unitPaint = try #require(paintedColumns(rep, from: view.unit.frame.minX, to: view.menuButton.frame.minX))
        let badgePaint = try #require(paintedColumns(rep, from: view.menuButton.frame.minX, to: view.bounds.width))
        #expect(abs((badgePaint.first - unitPaint.last) - 12) <= 1, "gap \(badgePaint.first - unitPaint.last)")
        let fieldPaint = try #require(paintedColumns(rep, from: 0, to: view.unit.frame.minX))
        #expect(
            abs((unitPaint.first - fieldPaint.last) - SplitPaddingView.gapBeforeUnit) <= 1,
            "gap \(unitPaint.first - fieldPaint.last)")
    }

    @Test func theMenuButtonDrawsAChevronBadge() throws {
        let bench = SplitPaddingBench()
        let rep = try drawn(bench.view.menuButton)
        let far = 19.5, middle = 10.0
        for (x, y) in [(1.0, middle), (19.0, middle), (middle, 1.0), (middle, 19.0)] {
            #expect(try colour(in: rep, atPoint: x, y).alphaComponent > 0.03, "edge \(x),\(y)")
        }
        for (x, y) in [(0.5, 0.5), (far, 0.5), (0.5, far), (far, far)] {
            #expect(try colour(in: rep, atPoint: x, y).alphaComponent < 0.01, "corner \(x),\(y)")
        }
        let fill = try colour(in: rep, atPoint: 3, middle)
        #expect(abs(fill.alphaComponent - 0.078) < 0.02, "fill alpha \(fill.alphaComponent)")
        #expect(fill.redComponent + fill.greenComponent + fill.blueComponent < 0.05)
        var darkest = 0.0
        for px in 0..<16 {
            for py in 0..<24 {
                darkest = max(darkest, try colour(in: rep, atPoint: 6 + CGFloat(px) / 2, 4 + CGFloat(py) / 2).alphaComponent)
            }
        }
        #expect(abs(darkest - 0.85) < 0.06, "chevron alpha \(darkest)")
    }

    @Test func theMenuListsTheChoicesAndTicksTheOneInForce() {
        let bench = SplitPaddingBench()
        let titles = ["None", "Small (8 pt)", "Medium (16 pt)", "Large (24 pt)"]
        var menu = bench.openMenu()
        #expect(menu.items.map(\.title) == titles)
        #expect(menu.items.map { $0.state == .on } == [true, false, false, false])
        #expect((bench.view.menuButton.cell as! NSPopUpButtonCell).pullsDown == false)
        #expect(bench.view.menuButton.indexOfSelectedItem == 0)

        bench.type("8")
        bench.pressReturn()
        menu = bench.openMenu()
        #expect(menu.items.map { $0.state == .on } == [false, true, false, false])
        #expect(bench.view.menuButton.indexOfSelectedItem == 0)

        bench.type("12")
        bench.pressReturn()
        menu = bench.openMenu()
        #expect(menu.items.allSatisfy { $0.state == .off })
        #expect(bench.view.menuButton.indexOfSelectedItem == 0)

        let typed = SplitPaddingBench()
        typed.type("8")
        let opened = typed.openMenu()
        #expect(opened.items.map { $0.state == .on } == [false, true, false, false])
        #expect(typed.view.menuButton.indexOfSelectedItem == 0)
    }

    @Test func aPickSendsTheChoiceOnceAndShowsItsNumber() throws {
        let bench = SplitPaddingBench()
        try bench.pick("Medium (16 pt)")
        #expect(bench.picks == [SplitPadding(16)])
        #expect(bench.fieldText == "16")
        #expect(bench.sentTexts.isEmpty)
    }

    @Test(arguments: ["return", "focus", "menu", "key", "terminate"])
    func typedTextTakesEffectAtEachMoment(moment: String) {
        let bench = SplitPaddingBench(padding: 16)
        bench.type("24")
        bench.happen(moment)
        #expect(bench.sentTexts == ["24"])
        #expect(bench.fieldText == "24")
    }

    @Test(arguments: ["return", "focus", "menu", "key", "terminate"])
    func nothingTypedSendsNothing(moment: String) {
        let bench = SplitPaddingBench(padding: 16)
        bench.window.makeFirstResponder(bench.field)
        bench.happen(moment)
        #expect(bench.sentTexts.isEmpty)
        #expect(bench.fieldText == "16")
    }

    @Test func theFieldShowsWhatTheRuleMakesOfTheText() {
        let bench = SplitPaddingBench(padding: 16)
        bench.type("250")
        bench.pressReturn()
        #expect(bench.fieldText == "100")
        bench.render(16)
        bench.type("abc")
        bench.moveFocusAway()
        #expect(bench.fieldText == "16")
        bench.type("")
        bench.pressReturn()
        #expect(bench.fieldText == "16")
        bench.type("12.5")
        bench.pressReturn()
        #expect(bench.fieldText == "13")
        bench.type("-5")
        bench.pressReturn()
        #expect(bench.fieldText == "0")
    }

    @Test func aRenderNeverWipesTypedText() {
        let bench = SplitPaddingBench(padding: 16)
        bench.type("2")
        bench.render()
        #expect(bench.field.currentEditor()?.string == "2")
        #expect(bench.sentTexts.isEmpty)
    }

    @Test func escapeSendsTheTextAndHandsTheCommandToTheWindow() {
        let bench = SplitPaddingBench(padding: 16)
        bench.type("24")
        bench.pressEscape()
        #expect(bench.sentTexts == ["24"])
        #expect(bench.window.cancels == 1)
    }
}

extension SplitPaddingBench {
    func happen(_ moment: String) {
        switch moment {
        case "return": pressReturn()
        case "focus": moveFocusAway()
        case "menu": _ = openMenu()
        case "key": resignKey()
        default: terminate()
        }
    }
}
