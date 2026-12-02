import Foundation
import LauncherCore
import Testing

/// The corner the gesture illustrations draw their thumb in follows the Hold thumb setting and the corner drawn. The
/// 1-finger gesture always needs the thumb, so its illustration and hand guide always draw it.
@MainActor @Suite struct IllustrationThumbTests {
    private static let thumblessGestures: [Gesture] = [.two, .three, .four, .five]

    private func startedWorld(attached: [Trackpad] = [.macBook14]) -> World {
        let world = World(apps: ["Arc"], attached: attached)
        world.launcher.start()
        world.launcher.openedByHand()
        return world
    }

    private func thumbs(_ world: World) -> [ThumbCorner?] {
        Gesture.allCases.map { world.launcher.thumbCorner(drawnFor: $0) }
    }

    @Test(arguments: ThumbCorner.allCases) func gesturePicturesDrawTheThumbInTheCornerPicked(corner: ThumbCorner) {
        let world = startedWorld()

        world.launcher.setThumbCorner(corner)

        #expect(thumbs(world) == Array(repeating: corner, count: 5))
        #expect(world.launcher.drawnThumbCorner == corner)
    }

    @Test(arguments: ThumbCorner.allCases) func turningHoldThumbOffTakesTheThumbOffTheTwoToFiveFingerPicturesOnly(
        corner: ThumbCorner
    ) {
        let world = startedWorld()
        world.launcher.setThumbCorner(corner)

        world.launcher.setHoldThumb(on: false)
        #expect(thumbs(world) == [corner, nil, nil, nil, nil])
        #expect(world.launcher.drawnThumbCorner == corner)

        world.launcher.setHoldThumb(on: true)
        #expect(thumbs(world) == Array(repeating: corner, count: 5))
    }

    @Test func aCornerPickWhileHoldThumbIsOffMovesOnlyTheOneFingerPicturesThumb() {
        let world = startedWorld()
        world.launcher.setHoldThumb(on: false)

        world.launcher.setThumbCorner(.bottomRight)

        #expect(thumbs(world) == [.bottomRight, nil, nil, nil, nil])
        #expect(world.launcher.drawnThumbCorner == .bottomRight)
    }

    @Test func aTrackpadComingAndGoingWhileHoldThumbIsOffMovesOnlyTheCornerDrawn() {
        let world = startedWorld(attached: [.macBook14, .magicTrackpad])
        world.launcher.setExternalThumbCorner(.bottomLeft)
        world.launcher.setHoldThumb(on: false)
        var seen = [thumbs(world)]

        world.hardware.detach(Trackpad.magicTrackpad.id)
        seen.append(thumbs(world))
        world.hardware.attach(.magicTrackpad)
        seen.append(thumbs(world))

        #expect(seen == [
            [.bottomLeft, nil, nil, nil, nil], [.topLeft, nil, nil, nil, nil], [.bottomLeft, nil, nil, nil, nil],
        ])
    }

    @Test func holdThumbOffIsStillOffAfterARelaunch() {
        let world = startedWorld()
        world.launcher.setHoldThumb(on: false)

        world.relaunch().start()
        world.launcher.openedByHand()

        #expect(Self.thumblessGestures.allSatisfy { world.launcher.thumbCorner(drawnFor: $0) == nil })
        #expect(world.launcher.thumbCorner(drawnFor: .one) == .topLeft)
    }

    @Test func theHandGuideShowsOnlyWhileTheCornerDrawnIsTopLeft() {
        let world = startedWorld()
        #expect(world.launcher.showsHandGuide)

        for corner in [ThumbCorner.topRight, .bottomLeft, .bottomRight] {
            world.launcher.setThumbCorner(corner)
            #expect(world.launcher.showsHandGuide == false)
        }

        world.launcher.setThumbCorner(.topLeft)
        #expect(world.launcher.showsHandGuide)
    }

    @Test func theHandGuideFollowsTheExternalTrackpadComingAndGoing() {
        let world = startedWorld(attached: [.macBook14, .magicTrackpad])
        world.launcher.setExternalThumbCorner(.bottomLeft)
        #expect(world.launcher.showsHandGuide == false)

        world.hardware.detach(Trackpad.magicTrackpad.id)
        #expect(world.launcher.showsHandGuide)

        world.hardware.attach(.magicTrackpad)
        #expect(world.launcher.showsHandGuide == false)
    }

    @Test(arguments: ThumbCorner.allCases) func theHandGuideIgnoresHoldThumb(corner: ThumbCorner) {
        let world = startedWorld()
        world.launcher.setThumbCorner(corner)

        world.launcher.setHoldThumb(on: false)
        #expect(world.launcher.showsHandGuide == (corner == .topLeft))

        world.relaunch().start()
        world.launcher.openedByHand()
        #expect(world.launcher.showsHandGuide == (corner == .topLeft))
    }
}
