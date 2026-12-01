import AppKit
import SwiftUI

/// The borderless, non-activating window that hosts the notch UI.
///
/// Collapsed it is click-through; expanded it accepts clicks and can become key
/// so the notes editor can receive typing — without activating the app on hover.
final class NotchPanel: NSPanel {
    /// Set while the island is open. Focus is only taken when the user clicks,
    /// never on hover.
    var allowsKey = false
    var onEscape: (() -> Void)?

    init(contentRect: NSRect, model: IslandModel, shelf: ShelfModel, music: NowPlayingModel, onEscape: @escaping () -> Void) {
        self.onEscape = onEscape

        super.init(
            contentRect: contentRect,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        isFloatingPanel = true
        level = .statusBar
        collectionBehavior = [
            .canJoinAllSpaces,
            .stationary,
            .fullScreenAuxiliary,
            .ignoresCycle
        ]

        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        hidesOnDeactivate = false
        isMovable = false
        isMovableByWindowBackground = false
        // Collapsed island is decoration only: clicks belong to the app underneath.
        ignoresMouseEvents = true

        let hosting = NSHostingView(
            rootView: NotchRootView(model: model, shelf: shelf, music: music, onEscape: onEscape)
        )
        hosting.frame = NSRect(origin: .zero, size: contentRect.size)
        hosting.autoresizingMask = [.width, .height]
        contentView = hosting
    }

    override var canBecomeKey: Bool { allowsKey }
    override var canBecomeMain: Bool { false }

    /// Esc inside the editor arrives here when the panel is key.
    override func cancelOperation(_ sender: Any?) {
        onEscape?()
    }
}
