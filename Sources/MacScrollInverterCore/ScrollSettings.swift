import Foundation

public struct ScrollSettings: Equatable, Sendable {
    /// Master switch for mouse-only scroll inversion.
    public var isEnabled: Bool

    /// Invert vertical scroll wheel movement (Axis 1).
    public var invertVertical: Bool

    /// Invert horizontal scroll wheel movement (Axis 2, e.g. thumb/tilt wheels).
    public var invertHorizontal: Bool

    /// Also invert continuous scroll events that have no touch or momentum gesture phases.
    /// This supports smooth-scrolling / high-resolution mice (such as Logitech MX mice)
    /// while still leaving MacBook trackpads and Magic Trackpads untouched.
    public var includeSmoothScrollMice: Bool

    public init(
        isEnabled: Bool = true,
        invertVertical: Bool = true,
        invertHorizontal: Bool = false,
        includeSmoothScrollMice: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.invertVertical = invertVertical
        self.invertHorizontal = invertHorizontal
        self.includeSmoothScrollMice = includeSmoothScrollMice
    }
}
