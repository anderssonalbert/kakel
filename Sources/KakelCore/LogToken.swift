/// A short word for the log, such as a bundle ID or a version number.
///
/// Only letters, digits, `.`, `-` and `_` are allowed, up to 128 characters, so a
/// window title or other free text cannot pass as a token (DECISIONS D25).
/// Anything else becomes `unknown`.
public struct LogToken: Sendable, Equatable, CustomStringConvertible {
    public static let unknown = LogToken(checked: "unknown")
    static let maxLength = 128

    /// The checked text.
    public let value: String

    public var description: String { value }

    /// `nil` input or text with other characters gives `unknown`.
    public init(_ text: String?) {
        guard let text, !text.isEmpty, text.count <= Self.maxLength,
              text.unicodeScalars.allSatisfy(Self.isAllowed) else {
            self = .unknown
            return
        }
        value = text
    }

    private init(checked: String) {
        value = checked
    }

    private static func isAllowed(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar {
        case "a"..."z", "A"..."Z", "0"..."9", ".", "-", "_": true
        default: false
        }
    }
}
