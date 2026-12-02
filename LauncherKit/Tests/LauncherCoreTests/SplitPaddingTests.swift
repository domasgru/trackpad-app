import Foundation
import Testing
@testable import LauncherCore

@MainActor @Suite struct SplitPaddingTests {
    private func B(_ name: String) -> BundleID { World.bundleID(name) }
    private func half(_ side: SplitSide, _ padding: Int, _ display: DisplayID = World.D1) -> ScreenHalf {
        ScreenHalf(side: side, display: display, padding: SplitPadding(padding))
    }

    private func world(running: [String], accessGranted: Bool = true) -> World {
        let world = World.switcherWorld(
            apps: ["Mail", "Notes", "Safari"], running: ["Mail"] + running, frontmost: "Mail",
            accessGranted: accessGranted)
        world.split("Notes", "Safari", on: .one)
        return world
    }

    private func placed(_ world: World) -> [RecordingSystemActions.WindowPlacement] { world.system.windowPlacements }

    private func placement(_ app: String, _ side: SplitSide, _ padding: Int) -> RecordingSystemActions.WindowPlacement {
        .init(app: B(app), half: half(side, padding))
    }

    /// Everything the 1.2.0 record holds, as this version reads it.
    private struct Snapshot: Equatable {
        let rows: [GestureRow]
        let corners: ThumbCorners
        let switches: [Bool]
    }

    private func snapshot(_ launcher: Launcher) -> Snapshot {
        Snapshot(
            rows: launcher.rows, corners: launcher.thumbCorners,
            switches: [
                launcher.isLaunchAnimationOn, launcher.isSwipeOn, launcher.isSwapOn, launcher.isWindowSwipeOn,
                launcher.isHideBackgroundAppsOn, launcher.isHoldThumbOn,
            ])
    }

    private func flipEverySwitch(_ launcher: Launcher) {
        launcher.setLaunchAnimation(on: false)
        launcher.setSwipe(on: false)
        launcher.setSwap(on: false)
        launcher.setWindowSwipe(on: true)
        launcher.setHideBackgroundApps(on: true)
        launcher.setHoldThumb(on: false)
    }

    // MARK: Saving

    @Test func aChangedPaddingIsSavedAtOnceBesideTheRecordAndIsWhatTheNextSessionFiresWith() {
        let world = world(running: ["Notes", "Safari"])
        let recordBefore = world.settingsRecordBytes()

        world.launcher.setSplitPadding(SplitPadding(16))

        #expect(world.suiteDomain()["splitScreenPadding"] as? Int == 16)
        #expect(world.settingsRecordBytes() == recordBefore)

        world.relaunch().start()
        world.tap(1)
        #expect(world.launcher.splitPadding == SplitPadding(16))
        #expect(placed(world) == [placement("Notes", .left, 16), placement("Safari", .right, 16)])
    }

    @Test func anEqualPaddingWritesNothing() {
        let world = world(running: [])
        world.launcher.setSplitPadding(SplitPadding())
        #expect(world.suiteDomain()["splitScreenPadding"] == nil)
    }

    enum Saved: Sendable {
        case integer(Int)
        case text(String)
        case fraction(Double)
        case flag(Bool)

        var value: Any {
            switch self {
            case .integer(let value): value
            case .text(let value): value
            case .fraction(let value): value
            case .flag(let value): value
            }
        }
    }

    @Test(arguments: [
        (saved: Saved.integer(250), expected: 100), (.integer(-5), 0), (.text("16"), 0), (.integer(42), 42),
        (.fraction(16.5), 0), (.flag(true), 0),
    ])
    func aSavedValueIsClampedAndAnythingThatIsNotAnIntegerReadsAsZero(saved: Saved, expected: Int) throws {
        let world = World()
        world.seedSettingsRecord(
            try PropertyListSerialization.data(fromPropertyList: ["isSwipeOn": true], format: .binary, options: 0))
        world.seedSuite(["splitScreenPadding": saved.value])
        world.relaunch().start()
        #expect(world.launcher.splitPadding == SplitPadding(expected))
        #expect(world.freshStore().load() != nil)
    }

    @Test func aPaddingKeyNeitherEndsNorFakesAFirstRun() {
        let world = World()
        world.seedSuite(["splitScreenPadding": 16])
        world.relaunch().start()
        #expect(world.freshStore().load() == nil)
        #expect(world.launcher.splitPadding == SplitPadding(16))
    }

    @Test func thePaddingIsAlwaysWithinRange() {
        #expect(SplitPadding(101).points == 100)
        #expect(SplitPadding(Int.max).points == 100)
        #expect(SplitPadding(-1).points == 0)
        #expect(SplitPadding(Int.min).points == 0)
        #expect(SplitPadding(37).points == 37)
    }

    // MARK: Compatibility with 1.2.0

    private func recordOf120(_ world: World) throws -> Data {
        func app(_ name: String) -> PersistenceTests.Version120Settings.App {
            let entry = world.app(name)
            return .init(bundleID: .init(rawValue: entry.bundleID.rawValue), name: entry.name, lastKnownURL: entry.url)
        }
        var settings = PersistenceTests.Version120Settings()
        settings.assignments = [
            .one: .init(first: app("Notes"), second: app("Safari")),
            .two: .init(first: app("Mail")),
        ]
        settings.handMode = .left
        settings.isThumbAtBottom = true
        settings.isLaunchAnimationOn = false
        settings.isSwipeOn = false
        settings.isSwapOn = false
        settings.isWindowSwipeOn = true
        settings.hasAskedForScreenRecording = true
        settings.isHideBackgroundAppsOn = true
        settings.isHoldThumbOn = false
        let encoder = PropertyListEncoder()
        encoder.outputFormat = .binary
        return try encoder.encode(settings)
    }

    @Test func settingsSavedBy120OpenWithPaddingZeroAndEverythingElseKept() throws {
        let world = World(apps: ["Mail", "Notes", "Safari"])
        world.seedSettingsRecord(try recordOf120(world))
        #expect(world.suiteDomain()["splitScreenPadding"] == nil)

        world.relaunch().start()

        let launcher = world.launcher
        #expect(launcher.splitPadding == SplitPadding())
        #expect(
            try launcher.rows.first { $0.gesture == .one }?.apps
                == .two(first: .present(world.app("Notes")), second: .present(world.app("Safari"))))
        #expect(try launcher.rows.first { $0.gesture == .two }?.apps == .one(.present(world.app("Mail"))))
        #expect(launcher.thumbCorners == .single(.bottomRight))
        #expect(
            [
                launcher.isLaunchAnimationOn, launcher.isSwipeOn, launcher.isSwapOn, launcher.isWindowSwipeOn,
                launcher.isHideBackgroundAppsOn, launcher.isHoldThumbOn,
            ] == [false, false, false, true, true, false])
        let loaded = try #require(world.freshStore().load())
        #expect(loaded.hasAskedForScreenRecording)
    }

    private func configured120World() -> World {
        let world = world(running: ["Notes", "Safari"])
        world.launcher.setAssignment(.app(world.app("Mail")), for: .two)
        world.launcher.setThumbCorner(.bottomRight)
        flipEverySwitch(world.launcher)
        world.launcher.setSplitPadding(SplitPadding(16))
        return world
    }

    @Test func settingsSavedByThisVersionOpenIn120WithEveryGestureAndSwitchAsSaved() throws {
        let world = configured120World()
        let old = try PropertyListDecoder().decode(
            PersistenceTests.Version120Settings.self, from: try #require(world.settingsRecordBytes()))

        #expect(old.assignments[.one]?.first.bundleID.rawValue == B("Notes").rawValue)
        #expect(old.assignments[.one]?.second?.bundleID.rawValue == B("Safari").rawValue)
        #expect(old.assignments[.two]?.first.bundleID.rawValue == B("Mail").rawValue)
        #expect(old.assignments[.two]?.second == nil)
        #expect(old.handMode == .left)
        #expect(old.isThumbAtBottom)
        #expect(!old.isLaunchAnimationOn)
        #expect(!old.isSwipeOn)
        #expect(!old.isSwapOn)
        #expect(old.isWindowSwipeOn)
        #expect(old.isHideBackgroundAppsOn)
        #expect(!old.isHoldThumbOn)
    }

    @Test func aSaveBy120LeavesThePaddingAndEveryOtherSettingAsTheyWere() throws {
        let world = configured120World()
        let before = snapshot(world.launcher)

        try world.version120Saves { $0.isSwipeOn = true }
        world.relaunch().start()
        world.tapWithoutThumb(1)

        #expect(world.launcher.splitPadding == SplitPadding(16))
        #expect(placed(world) == [placement("Notes", .left, 16), placement("Safari", .right, 16)])
        #expect(world.launcher.isSwipeOn)
        let after = snapshot(world.launcher)
        #expect(after.rows == before.rows)
        #expect(after.corners == before.corners)
        var expectedSwitches = before.switches
        expectedSwitches[1] = true
        #expect(after.switches == expectedSwitches)
    }

    // MARK: Placement

    @Test func aWindowThatShowsLaterLandsInTheHalfOfThePaddingTheGestureFiredWith() {
        let world = world(running: ["Notes"])
        world.launcher.setSplitPadding(SplitPadding(16))
        world.tap(1)
        #expect(placed(world) == [placement("Notes", .left, 16)])

        world.report(.finishedLaunching, for: "Safari")
        world.report(.windowShown, for: "Safari")
        #expect(placed(world) == [placement("Notes", .left, 16), placement("Safari", .right, 16)])
    }

    @Test func aPaddingChangedBetweenTheFireAndTheLateWindowDoesNotReachIt() {
        let world = world(running: ["Notes"])
        world.launcher.setSplitPadding(SplitPadding(16))
        world.tap(1)

        world.launcher.setSplitPadding(SplitPadding(24))
        world.report(.finishedLaunching, for: "Safari")
        world.report(.windowShown, for: "Safari")

        #expect(placed(world) == [placement("Notes", .left, 16), placement("Safari", .right, 16)])
    }

    @Test func aPaddingChangedBeforeAFollowedWindowShowsDoesNotReachIt() {
        let world = world(running: ["Notes", "Safari"])
        world.launcher.setSplitPadding(SplitPadding(16))
        world.tap(1)

        world.launcher.setSplitPadding(SplitPadding(24))
        world.report(.finishedLaunching, for: "Safari")
        world.report(.windowShown, for: "Safari")

        #expect(
            placed(world) == [placement("Notes", .left, 16), placement("Safari", .right, 16), placement("Safari", .right, 16)])
    }

    @Test func aChangeOfPaddingMovesNothingUntilTheNextFire() {
        let world = world(running: ["Notes", "Safari"])
        world.tap(1)
        #expect(placed(world) == [placement("Notes", .left, 0), placement("Safari", .right, 0)])
        let brought = world.system.splits.count

        world.launcher.setSplitPadding(SplitPadding(24))
        #expect(placed(world).count == 2)
        #expect(world.system.splits.count == brought)

        world.tap(1)
        #expect(Array(placed(world)[2...]) == [placement("Notes", .left, 24), placement("Safari", .right, 24)])
    }

    @Test func withoutAccessibilityAPaddedSplitBringsBothAppsForwardAndPlacesNothing() throws {
        let world = world(running: ["Notes"], accessGranted: false)
        world.launcher.setSplitPadding(SplitPadding(16))

        world.tap(1)
        #expect(placed(world).isEmpty)
        world.report(.finishedLaunching, for: "Safari")
        world.report(.windowShown, for: "Safari")

        #expect(placed(world).isEmpty)
        #expect(world.system.pointerDisplayReads == 0)
        let split = try #require(world.system.splits.first)
        #expect(world.system.splits.count == 1)
        #expect([split.arrival.first.app.bundleID, split.arrival.second.app.bundleID] == [B("Notes"), B("Safari")])
    }
}
