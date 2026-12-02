import Foundation
import Testing
@testable import LauncherCore

@MainActor @Suite struct SplitPaddingRowTests {
    private func splitWorld(accessGranted: Bool = true) -> World {
        let world = World.switcherWorld(
            apps: ["Mail", "Notes", "Safari"], running: ["Mail", "Notes", "Safari"], frontmost: "Mail",
            accessGranted: accessGranted)
        world.split("Notes", "Safari", on: .one)
        return world
    }

    @Test func theRowShowsWhileAnyGestureHoldsASecondApp() {
        let world = World.switcherWorld(apps: ["Mail", "Notes", "Safari"], frontmost: "Mail")
        world.launcher.setAssignment(.app(world.app("Notes")), for: .one)
        world.launcher.setAssignment(.app(world.app("Mail")), for: .three)
        #expect(world.launcher.showsSplitPadding == false)

        world.launcher.setSecondApp(.app(world.app("Safari")), for: .one)
        #expect(world.launcher.showsSplitPadding)
        #expect(world.launcher.splitPadding == .zero)

        world.launcher.removeSecondApp(for: .one)
        #expect(world.launcher.showsSplitPadding == false)

        world.launcher.setSecondApp(.app(world.app("Safari")), for: .one)
        world.launcher.setSecondApp(.app(world.app("Safari")), for: .three)
        world.launcher.removeSecondApp(for: .one)
        #expect(world.launcher.showsSplitPadding)
    }

    @Test func thePaddingIsKeptWhileTheRowIsHidden() {
        let world = splitWorld()
        world.launcher.setSplitPadding(SplitPadding(16))
        world.launcher.removeSecondApp(for: .one)
        #expect(world.launcher.showsSplitPadding == false)
        #expect(world.launcher.splitPadding == SplitPadding(16))
        #expect(world.suiteDomain()["splitScreenPadding"] as? Int == 16)

        world.launcher.setAssignment(.app(world.app("Mail")), for: .two)
        world.launcher.setSecondApp(.app(world.app("Safari")), for: .two)
        #expect(world.launcher.showsSplitPadding)
        #expect(world.launcher.splitPadding == SplitPadding(16))
    }

    @Test func theRowShowsWithoutAccessibility() {
        let world = World.switcherWorld(
            apps: ["Mail", "Notes", "Safari"], running: ["Mail"], frontmost: "Mail", accessGranted: false)
        world.launcher.setSplitPadding(SplitPadding(16))
        world.split("Notes", "Safari", on: .one)
        world.openSettings()
        #expect(world.launcher.showsSplitPadding)
        #expect(world.launcher.splitPadding == SplitPadding(16))
    }

    @Test(arguments: [
        (0, "12", 12), (16, "250", 100), (16, "-5", 0), (0, "12.5", 13), (16, "abc", 16), (16, "16 pt", 16),
        (16, "", 16), (16, " 12 ", 12), (16, "1e2", 16), (16, "+5", 16), (16, "12,5", 16), (0, "100.5", 100),
        (16, "0.4", 0), (0, String(repeating: "9", count: 39), 100),
    ])
    func typedTextFollowsTheRule(before: Int, typed: String, after: Int) {
        let world = splitWorld()
        world.launcher.setSplitPadding(SplitPadding(before))
        let answer = world.launcher.setSplitPadding(typed: typed)
        #expect(answer == SplitPadding(after))
        #expect(world.launcher.splitPadding == SplitPadding(after))
        #expect(world.suiteDomain()["splitScreenPadding"] as? Int ?? 0 == after)
    }

    @Test func typedPaddingReachesTheNextFire() {
        let world = splitWorld()
        world.launcher.setSplitPadding(.zero)
        world.launcher.setSplitPadding(typed: "24")
        world.tap(1)
        let placements = world.system.windowPlacements
        #expect(placements.count == 2)
        #expect(placements.allSatisfy { $0.half.padding == SplitPadding(24) })
    }

    @Test(arguments: [(SplitPaddingChoice.none, 0), (.small, 8), (.medium, 16), (.large, 24)])
    func eachChoiceIsItsPaddingAndComesBackFromIt(choice: SplitPaddingChoice, points: Int) {
        let world = splitWorld()
        world.launcher.setSplitPadding(SplitPadding(points))
        #expect(world.launcher.splitPadding.points == points)
        #expect(world.launcher.splitPadding.choice == choice)
        #expect(choice.padding == SplitPadding(points))
    }

    @Test func aTypedNumberIsAChoiceOnlyWhenItIsOneOfTheFour() {
        let world = splitWorld()
        world.launcher.setSplitPadding(typed: "12")
        #expect(world.launcher.splitPadding.choice == nil)
        world.launcher.setSplitPadding(typed: "8")
        #expect(world.launcher.splitPadding.choice == .small)
    }

    @Test func theMenuTitlesAndRowCopyAreFixed() {
        #expect(SplitPaddingChoice.allCases.map { Copy.splitPaddingTitle($0) } == [
            "None", "Small (8 pt)", "Medium (16 pt)", "Large (24 pt)",
        ])
        #expect(Copy.splitScreenPadding == "Split screen padding")
        #expect(Copy.pointsUnit == "pt")
    }
}
