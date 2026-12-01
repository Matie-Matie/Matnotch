import Foundation

/// Pointer intent uses stable hit regions, never an in-flight closing shape.
struct HoverIntent {
    enum Action { case open, close }

    var hotZone: CGRect = .zero
    var islandZone: CGRect = .zero
    private(set) var expanded = false
    private var armed = true
    private var exitTime: TimeInterval?

    static let exitGrace: TimeInterval = 0.14
    static let exitSlack: CGFloat = 6

    mutating func setExpanded(_ value: Bool, mouse: CGPoint) {
        expanded = value
        exitTime = nil
        // Escape under the cursor stays closed until a fresh notch entry.
        armed = !hotZone.contains(mouse)
    }

    mutating func sample(mouse: CGPoint, now: TimeInterval) -> Action? {
        guard !hotZone.isEmpty else { return nil }
        if expanded {
            if islandZone.insetBy(dx: -Self.exitSlack, dy: -Self.exitSlack).contains(mouse) {
                exitTime = nil
            } else if let exitTime {
                if now - exitTime >= Self.exitGrace { return .close }
            } else {
                exitTime = now
            }
            return nil
        }
        if !hotZone.contains(mouse) {
            armed = true
        } else if armed {
            armed = false
            return .open
        }
        return nil
    }
}
