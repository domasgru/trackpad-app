import Foundation
@testable import LauncherCore

extension PersistenceTests {
    /// What version 1.2.0 reads and writes under `settings`, frozen from commit 50fb879's `Settings` and `Assignment`;
    /// never regenerate it. It shares no type with the live settings, so a wire change shows up here.
    struct Version120Settings: Codable {
        struct App: Codable, Equatable {
            struct ID: Codable, Equatable { var rawValue: String }

            var bundleID: ID
            var name: String
            var lastKnownURL: URL
        }

        struct Assignment: Codable, Equatable {
            var first: App
            var second: App?

            private enum SecondKey: String, CodingKey { case secondApp }

            init(first: App, second: App? = nil) {
                self.first = first
                self.second = second
            }

            init(from decoder: any Decoder) throws {
                first = try App(from: decoder)
                second = try decoder.container(keyedBy: SecondKey.self).decodeIfPresent(App.self, forKey: .secondApp)
            }

            func encode(to encoder: any Encoder) throws {
                try first.encode(to: encoder)
                var container = encoder.container(keyedBy: SecondKey.self)
                try container.encodeIfPresent(second, forKey: .secondApp)
            }
        }

        enum Finger: Int, Codable, CodingKeyRepresentable { case one = 1, two, three, four, five }
        enum HandMode: String, Codable { case right, left }

        var handMode: HandMode = .right
        var isThumbAtBottom = false
        var assignments: [Finger: Assignment] = [:]
        var isLaunchAnimationOn = true
        var isSwipeOn = true
        var isSwapOn = true
        var isWindowSwipeOn = false
        var hasAskedForScreenRecording = false
        var isHideBackgroundAppsOn = false
        var isHoldThumbOn = true

        init() {}

        init(from decoder: any Decoder) throws {
            self.init()
            let container = try decoder.container(keyedBy: CodingKeys.self)
            handMode = try container.decodeIfPresent(HandMode.self, forKey: .handMode) ?? handMode
            isThumbAtBottom = try container.decodeIfPresent(Bool.self, forKey: .isThumbAtBottom) ?? isThumbAtBottom
            assignments = try container.decodeIfPresent([Finger: Assignment].self, forKey: .assignments) ?? assignments
            isLaunchAnimationOn =
                try container.decodeIfPresent(Bool.self, forKey: .isLaunchAnimationOn) ?? isLaunchAnimationOn
            isSwipeOn = try container.decodeIfPresent(Bool.self, forKey: .isSwipeOn) ?? isSwipeOn
            isSwapOn = try container.decodeIfPresent(Bool.self, forKey: .isSwapOn) ?? isSwapOn
            isWindowSwipeOn = try container.decodeIfPresent(Bool.self, forKey: .isWindowSwipeOn) ?? isWindowSwipeOn
            hasAskedForScreenRecording =
                try container.decodeIfPresent(Bool.self, forKey: .hasAskedForScreenRecording) ?? hasAskedForScreenRecording
            isHideBackgroundAppsOn =
                try container.decodeIfPresent(Bool.self, forKey: .isHideBackgroundAppsOn) ?? isHideBackgroundAppsOn
            isHoldThumbOn = try container.decodeIfPresent(Bool.self, forKey: .isHoldThumbOn) ?? isHoldThumbOn
        }
    }
}
