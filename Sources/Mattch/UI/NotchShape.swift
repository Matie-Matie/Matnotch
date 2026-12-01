import SwiftUI

/// The island silhouette: square top corners (they merge into the menu bar),
/// rounded bottom corners.
///
/// Width and height carry independent progress values as `animatableData`, so
/// SwiftUI interpolates the path with two different springs. Without this a
/// custom `Shape` re-renders at the final geometry and the motion snaps.
struct IslandShape: Shape {
    var widthProgress: CGFloat
    var heightProgress: CGFloat
    var collapsed: CGRect
    var expanded: CGRect
    var collapsedRadius: CGFloat = 9
    var expandedRadius: CGFloat = 26

    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(widthProgress, heightProgress) }
        set {
            widthProgress = newValue.first
            heightProgress = newValue.second
        }
    }

    func path(in bounds: CGRect) -> Path {
        let wp = min(max(widthProgress, 0), 1.2)
        let hp = min(max(heightProgress, 0), 1.2)

        let rect = CGRect(
            x: collapsed.minX + (expanded.minX - collapsed.minX) * wp,
            y: collapsed.minY + (expanded.minY - collapsed.minY) * hp,
            width: collapsed.width + (expanded.width - collapsed.width) * wp,
            height: collapsed.height + (expanded.height - collapsed.height) * hp
        )
        let radius = collapsedRadius + (expandedRadius - collapsedRadius) * hp
        return Self.path(in: rect, bottomRadius: radius)
    }

    static func path(in rect: CGRect, bottomRadius: CGFloat) -> Path {
        var path = Path()
        let radius = min(bottomRadius, rect.height, rect.width / 2)

        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - radius))
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX - radius, y: rect.maxY),
            control: CGPoint(x: rect.maxX, y: rect.maxY)
        )
        path.addLine(to: CGPoint(x: rect.minX + radius, y: rect.maxY))
        path.addQuadCurve(
            to: CGPoint(x: rect.minX, y: rect.maxY - radius),
            control: CGPoint(x: rect.minX, y: rect.maxY)
        )
        path.closeSubpath()
        return path
    }
}
