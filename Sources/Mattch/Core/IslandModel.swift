import SwiftUI

/// Shared UI state between the panel and its window controller.
///
/// Geometry shares one spring so the top-anchored surface stays coherent.
final class IslandModel: ObservableObject {
    @Published var widthProgress: CGFloat = 0
    @Published var heightProgress: CGFloat = 0
    /// Content fades/springs in slightly after the shape starts moving.
    @Published var contentProgress: CGFloat = 0

    @Published var isExpanded: Bool = false
    @Published var tab: MattchTab = .shelf
    var onShowSizing: (() -> Void)?

    /// Collapsed island rect in the canvas's top-left coordinate space.
    @Published var collapsedLocal: CGRect = .zero
    /// Expanded island rect in the canvas's top-left coordinate space.
    @Published var expandedLocal: CGRect = .zero
}

/// Retargetable expo-out motion. The silhouette moves as one surface;
/// content resolves just behind it, then leaves before the surface contracts.
struct MotionCurve {
    private static let factor: Double =
        ProcessInfo.processInfo.environment["MATTCH_SLOW"] == "1" ? 6 : 1

    let surface: Animation
    let content: Animation

    static let open = MotionCurve(
        surface: .timingCurve(0.16, 1, 0.3, 1, duration: 0.38 * factor),
        content: .timingCurve(0.16, 1, 0.3, 1, duration: 0.22 * factor).delay(0.045 * factor)
    )

    static let close = MotionCurve(
        surface: .timingCurve(0.16, 1, 0.3, 1, duration: 0.26 * factor),
        content: .timingCurve(0.16, 1, 0.3, 1, duration: 0.10 * factor)
    )
}

enum MattchTab: String, CaseIterable {
    case music = "Music"
    case shelf = "Shelf"
}
