import AppKit

/// Owns the notch panel and keeps it aligned with the cutout.
final class NotchWindowController {
    private var panel: NotchPanel?
    private var geometry: NotchGeometry?

    func start() {
        rebuild()
        logGeometry()
    }

    func refreshScreens() {
        rebuild()
        logGeometry()
    }

    private func rebuild() {
        panel?.orderOut(nil)
        panel = nil
        geometry = nil

        guard let geometry = NotchGeometry.main() else {
            NSLog("[Mattch] no notched screen detected — standing down")
            return
        }

        self.geometry = geometry
        let rect = geometry.collapsedRect

        let panel = NotchPanel(contentRect: rect)
        panel.setFrame(rect, display: false)
        panel.orderFrontRegardless()
        self.panel = panel
    }

    private func logGeometry() {
        guard let geometry else { return }
        let n = geometry.notchRect
        let c = geometry.collapsedRect
        NSLog(
            "[Mattch] notch=%.1fx%.1f @ (%.1f, %.1f) · collapsed=%.1fx%.1f @ (%.1f, %.1f)",
            n.width, n.height, n.minX, n.minY,
            c.width, c.height, c.minX, c.minY
        )
    }
}
