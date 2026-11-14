import AppKit
import SwiftUI

/// The borderless, non-activating window that hosts the notch UI.
///
/// Phase 0: static panel that sits exactly on the cutout.
/// Phase 1 will add click-through + hover expansion.
final class NotchPanel: NSPanel {

    init(contentRect: NSRect) {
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

        let hosting = NSHostingView(rootView: NotchRootView())
        hosting.frame = NSRect(origin: .zero, size: contentRect.size)
        hosting.autoresizingMask = [.width, .height]
        contentView = hosting
    }

    // Never steal focus from the frontmost app.
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}
