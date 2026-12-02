import CoreGraphics
import Foundation
import LauncherCore
import Testing

@testable import LauncherPlatform

@MainActor @Suite(.timeLimit(.minutes(1))) struct SplitPaddingPlacerTests {
    private static let notes = BundleID(rawValue: "com.test.notes")
    private static let safari = BundleID(rawValue: "com.test.safari")
    private static let display1 = DisplayID(rawValue: 1)
    private static let display2 = DisplayID(rawValue: 2)

    private struct Fixture {
        let primary: CGRect
        let visible: [DisplayID: CGRect]
    }

    private static let dockAtBottom = Fixture(primary: rect(0, 0, 1512, 982), visible: [display1: rect(0, 45, 1512, 900)])
    private static let secondDisplay = Fixture(
        primary: rect(0, 0, 1512, 982),
        visible: [display1: rect(0, 45, 1512, 900), display2: rect(1512, -98, 1920, 1055)])
    private static let oddWidth = Fixture(primary: rect(0, 0, 1511, 982), visible: [display1: rect(0, 0, 1511, 949)])
    private static let narrowDisplay = Fixture(primary: rect(0, 0, 1472, 982), visible: [display1: rect(0, 0, 1472, 949)])
    private static let plainDisplay = Fixture(primary: rect(0, 0, 1512, 982), visible: [display1: rect(0, 0, 1512, 949)])

    private static func rect(_ x: Double, _ y: Double, _ width: Double, _ height: Double) -> CGRect {
        CGRect(x: x, y: y, width: width, height: height)
    }

    private static func window(minimumWidth: Double? = nil) -> ScriptedPlacing.Window {
        var window = ScriptedPlacing.Window(rect(300, 300, 500, 332))
        window.minimumSize = minimumWidth.map { CGSize(width: $0, height: 0) }
        return window
    }

    private final class Finishes: Sendable {
        let stream: AsyncStream<BundleID>
        let callback: @Sendable (BundleID, FrontWindowPlacer.Outcome) -> Void

        init() {
            let (stream, continuation) = AsyncStream<BundleID>.makeStream()
            self.stream = stream
            callback = { app, _ in continuation.yield(app) }
        }

        func next() async {
            for await _ in stream { return }
        }
    }

    @MainActor private struct Harness {
        let calls: ScriptedPlacing
        let finishes = Finishes()
        let placer: FrontWindowPlacer

        init(_ fixture: Fixture, notes: ScriptedPlacing.Window, safari: ScriptedPlacing.Window) {
            let calls = ScriptedPlacing([102: .init(windows: [notes]), 101: .init(windows: [safari])])
            self.calls = calls
            let callback = finishes.callback
            placer = FrontWindowPlacer(
                calls: calls, screens: { PlacingScreens(primary: fixture.primary, visible: fixture.visible) },
                process: { $0 == SplitPaddingPlacerTests.notes ? 102 : $0 == SplitPaddingPlacerTests.safari ? 101 : nil },
                finished: callback)
        }

        func place(_ app: BundleID, _ side: SplitSide, on display: DisplayID, padding: Int) async {
            placer.place(app, in: ScreenHalf(side: side, display: display, padding: SplitPadding(padding)))
            await finishes.next()
        }

        var notesFrame: CGRect { calls.frame(pid: 102) }
        var safariFrame: CGRect { calls.frame(pid: 101) }
    }

    private func bothPlaced(
        _ fixture: Fixture, on display: DisplayID = SplitPaddingPlacerTests.display1, padding: Int
    ) async -> (notes: CGRect, safari: CGRect) {
        let harness = Harness(fixture, notes: Self.window(), safari: Self.window())
        await harness.place(Self.notes, .left, on: display, padding: padding)
        await harness.place(Self.safari, .right, on: display, padding: padding)
        return (harness.notesFrame, harness.safariFrame)
    }

    @Test func aPaddedSplitSurroundsBothWindowsAndSeparatesThemByThePadding() async {
        let a16 = await bothPlaced(Self.dockAtBottom, padding: 16)
        #expect(a16.notes == Self.rect(16, 53, 732, 868))
        #expect(a16.safari == Self.rect(764, 53, 732, 868))

        let a0 = await bothPlaced(Self.dockAtBottom, padding: 0)
        #expect(a0.notes == Self.rect(0, 37, 756, 900))
        #expect(a0.safari == Self.rect(756, 37, 756, 900))

        let b16 = await bothPlaced(Self.secondDisplay, on: Self.display2, padding: 16)
        #expect(b16.notes == Self.rect(1528, 41, 936, 1023))
        #expect(b16.safari == Self.rect(2480, 41, 936, 1023))

        let c8 = await bothPlaced(Self.oddWidth, padding: 8)
        #expect(c8.notes == Self.rect(8, 41, 744, 933))
        #expect(c8.safari == Self.rect(760, 41, 743, 933))
    }

    @Test func aWindowThatCannotBeNarrowerKeepsItsTopOuterCornerOnThePaddedHalf() async {
        let wideSafari = Harness(Self.narrowDisplay, notes: Self.window(), safari: Self.window(minimumWidth: 800))
        await wideSafari.place(Self.safari, .right, on: Self.display1, padding: 24)
        #expect(wideSafari.safariFrame == Self.rect(648, 57, 800, 901))

        let wideNotes = Harness(Self.narrowDisplay, notes: Self.window(minimumWidth: 800), safari: Self.window())
        await wideNotes.place(Self.notes, .left, on: Self.display1, padding: 24)
        #expect(wideNotes.notesFrame == Self.rect(24, 57, 800, 901))
    }

    @Test func aChangeOfPaddingPlacesTheWindowsAgainEvenWhereTheyWereLeft() async {
        let harness = Harness(Self.plainDisplay, notes: Self.window(), safari: Self.window(minimumWidth: 900))
        await harness.place(Self.notes, .left, on: Self.display1, padding: 0)
        await harness.place(Self.safari, .right, on: Self.display1, padding: 0)
        #expect(harness.notesFrame == Self.rect(0, 33, 756, 949))
        #expect(harness.safariFrame == Self.rect(612, 33, 900, 949))

        await harness.place(Self.notes, .left, on: Self.display1, padding: 16)
        await harness.place(Self.safari, .right, on: Self.display1, padding: 16)
        #expect(harness.notesFrame == Self.rect(16, 49, 732, 917))
        #expect(harness.safariFrame == Self.rect(596, 49, 900, 917))
    }
}
