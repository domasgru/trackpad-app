import Foundation
import LauncherCore
import Testing

/// Trackpad App is never a gesture's app: launching another copy of it would stop the copy that fired the gesture.
@MainActor @Suite struct TrackpadAppTargetTests {
    nonisolated private static let ids = [
        "com.domasgru.TrackpadLauncherApp", "com.domasgru.TrackpadLauncherApp.debug", "com.domasgru.TrackpadLauncher",
    ]

    private func world() -> World {
        let world = World(apps: ["Notes", "Safari"])
        world.install("Trackpad App", bundleID: Self.ids[0])
        world.install("Trackpad App Debug", in: world.downloads, bundleID: Self.ids[1])
        world.install("Trackpad Launcher", in: world.downloads, bundleID: Self.ids[2])
        return world
    }

    @Test(arguments: ids) func everyCopyIsTrackpadApp(id: String) {
        #expect(BundleID(rawValue: id).isTrackpadApp)
    }

    @Test func otherAppsAreNot() {
        #expect(BundleID(rawValue: "com.apple.Notes").isTrackpadApp == false)
        #expect(BundleID(rawValue: "com.domasgru.Other").isTrackpadApp == false)
    }

    @Test func thePickersNeverListIt() {
        let world = world()
        world.recordLaunch("Trackpad App")
        world.launcher.start()

        #expect(world.launcher.installedApps.all.map(\.name).contains("Trackpad App") == false)
        #expect(world.launcher.installedApps.all.map(\.name).contains("Notes"))
    }

    @Test func otherCannotChooseItAsAFirstOrASecondApp() {
        let world = world()
        world.launcher.start()
        world.launcher.setAssignment(.app(world.app("Notes")), for: .one)

        #expect(world.launcher.setAssignment(.appBundle(at: world.applications.appending(path: "Trackpad App.app")), for: .two) == nil)
        #expect(world.launcher.app(for: .two) == .unassigned)
        let debug = world.downloads.appending(path: "Trackpad App Debug.app")
        #expect(world.launcher.setSecondApp(.appBundle(at: debug), for: .one) == nil)
        #expect(world.launcher.showsSplitPadding == false)
    }

    @Test func aSavedSplitWithItFiresTheOtherAppAloneAndLaunchesNoCopy() throws {
        let world = world()
        var settings = Settings()
        let trackpadApp = AssignedApp(world.app("Trackpad App"))
        settings.assignments[.one] = Assignment(first: AssignedApp(world.app("Notes")), second: trackpadApp)
        world.store.save(settings)
        world.relaunch().start()

        #expect(try world.row(.one).second == .app(.missing(name: "Trackpad App", bundleID: BundleID(rawValue: Self.ids[0]))))
        world.tap(1)

        #expect(world.system.broughtToFront == [world.app("Notes")])
        #expect(world.system.splits.isEmpty)
    }
}
