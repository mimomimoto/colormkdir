/// A user-facing failure; its message is printed as is.
public struct ColorMkdirError: Error, Equatable, CustomStringConvertible {
    public let description: String

    public init(_ description: String) {
        self.description = description
    }
}
