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

    var mediaWingWidth: CGFloat = 0
    var expandedSize = CGSize(width: 560, height: 384)

    /// Extra height below the cutout used by the collapsed island "chin".
    static let chin: CGFloat = 7
    /// Horizontal bleed so the island reads slightly wider than the cutout.
    static let sideBleed: CGFloat = 2
    /// Expanded island size.
    static let expandedWidth: CGFloat = 560
    static let expandedHeight: CGFloat = 384
    /// Room for the width spring to overshoot without hitting the window edge.
    static let overshootX: CGFloat = 26
    static let overshootBottom: CGFloat = 20

    /// Rect the collapsed panel occupies.
    var collapsedRect: CGRect {
        CGRect(
            x: notchRect.minX - Self.sideBleed - mediaWingWidth,
            y: notchRect.minY - Self.chin,
            width: notchRect.width + (Self.sideBleed + mediaWingWidth) * 2,
            height: notchRect.height + Self.chin
        )
    }

    /// Rect the panel occupies when fully open.
    var expandedRect: CGRect {
        CGRect(
            x: notchRect.midX - expandedSize.width / 2,
            y: screen.frame.maxY - expandedSize.height,
            width: expandedSize.width,
            height: expandedSize.height
        )
    }

    /// The window is a little larger than the expanded island so the width
    /// spring can overshoot without being clipped by the window bounds.
    var canvasRect: CGRect {
        CGRect(
            x: expandedRect.minX - Self.overshootX,
            y: expandedRect.minY - Self.overshootBottom,
            width: expandedRect.width + Self.overshootX * 2,
            height: expandedRect.height + Self.overshootBottom
        )
    }

    /// Only the visible resting notch opens the island. No invisible halo.
    var hoverHotZone: CGRect { collapsedRect }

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
