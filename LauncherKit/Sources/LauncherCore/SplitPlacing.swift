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

    /// The field's rule: optional spaces around an optional minus sign, digits and optionally a full stop with digits.
    /// A number rounds half away from zero and clamps to the range before it becomes an integer, so any length is
    /// safe. Anything else, an empty text included, is nil.
    public init?(text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespaces)
        var body = Substring(trimmed)
        let isNegative = body.first == "-"
        if isNegative { body = body.dropFirst() }
        let parts = body.split(separator: ".", maxSplits: 1, omittingEmptySubsequences: false)
        let isDigits: (Substring) -> Bool = { !$0.isEmpty && $0.allSatisfy { $0.isASCII && $0.isNumber } }
        guard let whole = parts.first, isDigits(whole), parts.count == 1 || isDigits(parts[1]) else { return nil }
        guard let value = Double(body), value.isFinite else { return nil }
        let rounded = (isNegative ? -value : value).rounded(.toNearestOrAwayFromZero)
        self.init(Int(min(max(rounded, Double(Self.range.lowerBound)), Double(Self.range.upperBound))))
    }

    /// The menu's choice whose value this is, or none.
    public var choice: SplitPaddingChoice? { SplitPaddingChoice.allCases.first { $0.padding == self } }
}

/// The menu's four paddings, in menu order.
public enum SplitPaddingChoice: CaseIterable, Sendable {
    case none, small, medium, large

    public var padding: SplitPadding {
        switch self {
        case .none: SplitPadding(0)
        case .small: SplitPadding(8)
        case .medium: SplitPadding(16)
        case .large: SplitPadding(24)
        }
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
