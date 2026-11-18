/// Edges of a rect, in Cocoa coordinates: `top` is `maxY`, `bottom` is `minY`.
public struct Edges: OptionSet, Sendable, Hashable {
    public let rawValue: Int

    public init(rawValue: Int) {
        self.rawValue = rawValue
    }

    public static let left = Edges(rawValue: 1 << 0)
    public static let right = Edges(rawValue: 1 << 1)
    public static let top = Edges(rawValue: 1 << 2)
    public static let bottom = Edges(rawValue: 1 << 3)

    public static let all: Edges = [.left, .right, .top, .bottom]
}
