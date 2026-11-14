import AppKit

/// The physical camera-housing cutout on a screen.
///
/// Measured on the built-in display of this Mac (1710 × 1107 pt):
///   notch = 185 × 33.5 pt, centred horizontally at the top edge.
struct NotchGeometry {
    /// Screen that owns the notch.
    let screen: NSScreen
    /// Exact cutout rect in global screen coordinates (bottom-left origin).
    let notchRect: CGRect

    /// Extra height below the cutout used by the collapsed island "chin".
    static let chin: CGFloat = 7
    /// Horizontal bleed so the island reads slightly wider than the cutout.
    static let sideBleed: CGFloat = 2

    /// Rect the collapsed panel should occupy.
    var collapsedRect: CGRect {
        CGRect(
            x: notchRect.minX - Self.sideBleed,
            y: notchRect.minY - Self.chin,
            width: notchRect.width + Self.sideBleed * 2,
            height: notchRect.height + Self.chin
        )
    }

    /// The screen with a notch, if there is one.
    static func main() -> NotchGeometry? {
        let screens = NSScreen.screens
        let preferred = NSScreen.main ?? screens.first
        if let preferred, let geometry = geometry(for: preferred) {
            return geometry
        }
        // A notched Mac may be driving an external display as its main screen.
        for screen in screens {
            if let geometry = geometry(for: screen) {
                return geometry
            }
        }
        return nil
    }

    static func geometry(for screen: NSScreen) -> NotchGeometry? {
        let topInset = screen.safeAreaInsets.top
        guard topInset > 0,
              let leftArea = screen.auxiliaryTopLeftArea,
              let rightArea = screen.auxiliaryTopRightArea
        else { return nil }

        // On a notched screen the two auxiliary areas sit either side of the cutout.
        let width = rightArea.minX - leftArea.maxX
        guard width > 1, rightArea.minX > leftArea.maxX else { return nil }

        let rect = CGRect(
            x: leftArea.maxX,
            y: screen.frame.maxY - topInset,
            width: width,
            height: topInset
        )
        return NotchGeometry(screen: screen, notchRect: rect)
    }
}
