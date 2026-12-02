import Foundation

/// A display, by the window server's number, as `WindowID` wraps a window's. No frame crosses the port.
public struct DisplayID: Hashable, Sendable {
    public let rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }
}

/// The space around and between the two split windows, in whole points from 0 to 100. No value outside the range
/// exists: every integer is clamped on the way in.
public struct SplitPadding: Hashable, Sendable {
    public static let range = 0...100
    public static let zero = SplitPadding()

    public let points: Int

    public init(_ points: Int = 0) {
        self.points = min(max(points, Self.range.lowerBound), Self.range.upperBound)
    }
}

/// "The left half of that display's usable area, with this padding"; the adapter works out the rectangle when it
/// places.
public struct ScreenHalf: Equatable, Sendable {
    public let side: SplitSide
    public let display: DisplayID
    public let padding: SplitPadding
    public init(side: SplitSide, display: DisplayID, padding: SplitPadding) {
        self.side = side
        self.display = display
        self.padding = padding
    }
}

/// The latest split gesture's windows that may still be placed. At most one: every gesture that is not silent clears it
/// before deciding.
struct SplitPlacing: Equatable, Sendable {
    let first: BundleID
    let second: BundleID
    let display: DisplayID
    /// The padding in force when the gesture fired; a later change of the setting never reaches it.
    let padding: SplitPadding

    func half(of app: BundleID) -> ScreenHalf? {
        if app == first { return ScreenHalf(side: .left, display: display, padding: padding) }
        if app == second { return ScreenHalf(side: .right, display: display, padding: padding) }
        return nil
    }
}
