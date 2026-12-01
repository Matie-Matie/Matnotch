import AppKit
import SwiftUI

/// Owns the notch panel, shelf and sizing controls.
final class NotchWindowController {
    private var panel: NotchPanel?
    private var geometry: NotchGeometry?
    private let model = IslandModel()
    private let hover = HoverMonitor()
    private let shelf = ShelfModel()
    private let music = NowPlayingModel()
    private let sizing = IslandSize()
    private var settingsWindow: NSWindow?
    private var settingsCloseObserver: NSObjectProtocol?
    private var previousApp: NSRunningApplication?
    private var isExpanded = false

    deinit {
        if let settingsCloseObserver {
            NotificationCenter.default.removeObserver(settingsCloseObserver)
        }
    }

    // MARK: - Lifecycle

    func stop() { music.stop() }

    func start() {
        music.onAvailabilityChanged = { [weak self] in
            guard let self else { return }
            if self.music.track != nil && self.shelf.files.isEmpty { self.model.tab = .music }
            self.resizeIsland()
        }
        sizing.onChange = { [weak self] in self?.resizeIsland() }
        model.onShowSizing = { [weak self] in self?.showSizing() }
        hover.onEnterHotZone = { [weak self] in
            self?.expand()
        }
        hover.onExitIsland = { [weak self] in
            guard let self, self.settingsWindow?.isVisible != true else { return }
            self.collapse()
        }
        hover.onIslandPresenceChanged = { [weak self] inside in
            guard let self, self.isExpanded, let panel = self.panel else { return }
            panel.ignoresMouseEvents = !inside
        }

        rebuild()
        logGeometry()
        music.start()

        // QA hook: open immediately, pinned, for inspection and screenshots.
        if ProcessInfo.processInfo.environment["MATTCH_EXPANDED"] == "1" {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [weak self] in
                self?.hover.stop()
                self?.expand()
            }
        }
    }

    func refreshScreens() {
        rebuild()
        logGeometry()
    }

    private func rebuild() {
        isExpanded = false
        model.isExpanded = false
        model.widthProgress = 0
        model.heightProgress = 0
        model.contentProgress = 0

        panel?.orderOut(nil)
        panel = nil
        geometry = nil

        guard var geometry = NotchGeometry.main() else {
            hover.stop()
            NSLog("[Mattch] no notched screen detected — standing down")
            return
        }

        geometry.mediaWingWidth = music.track == nil ? 0 : 40
        geometry.expandedSize = sizing.fitted(to: geometry.screen.frame.size)
        self.geometry = geometry

        let canvas = geometry.canvasRect
        let expanded = geometry.expandedRect
        let collapsed = geometry.collapsedRect

        model.collapsedLocal = CGRect(
            x: collapsed.minX - canvas.minX,
            y: canvas.maxY - collapsed.maxY,
            width: collapsed.width,
            height: collapsed.height
        )
        model.expandedLocal = CGRect(
            x: expanded.minX - canvas.minX,
            y: canvas.maxY - expanded.maxY,
            width: expanded.width,
            height: expanded.height
        )

        let panel = NotchPanel(
            contentRect: canvas,
            model: model,
            shelf: shelf,
            music: music,
            onEscape: { [weak self] in self?.collapse() }
        )
        panel.setFrame(canvas, display: false)
        panel.orderFrontRegardless()
        self.panel = panel

        // Clicking into the island activates the app just enough to type.
        NotificationCenter.default.addObserver(
            forName: NSWindow.didBecomeKeyNotification,
            object: panel,
            queue: .main
        ) { [weak self] _ in
            guard let self else { return }
            if self.previousApp == nil {
                let front = NSWorkspace.shared.frontmostApplication
                if front?.processIdentifier != ProcessInfo.processInfo.processIdentifier {
                    self.previousApp = front
                }
            }
            NSApp.activate(ignoringOtherApps: true)
        }

        hover.update(hotZone: geometry.hoverHotZone, islandZone: expanded)
        hover.start()
    }

    private func showSizing() {
        if settingsWindow == nil {
            let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 408, height: 310),
                                  styleMask: [.titled, .closable], backing: .buffered, defer: false)
            window.title = "Mattch Settings"
            window.isReleasedWhenClosed = false
            window.contentView = NSHostingView(rootView: IslandSizeSettings(size: sizing, onDone: { [weak self] in
                self?.settingsWindow?.close()
            }))
            settingsCloseObserver = NotificationCenter.default.addObserver(
                forName: NSWindow.willCloseNotification, object: window, queue: .main
            ) { [weak self] _ in
                self?.collapse()
            }
            window.level = .floating
            window.center()
            settingsWindow = window
        }
        expand()
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
    }

    /// Resize the existing hosting view so files and drag state survive sizing changes.
    private func resizeIsland() {
        guard var geometry, let panel else { return }
        geometry.mediaWingWidth = music.track == nil ? 0 : 40
        geometry.expandedSize = sizing.fitted(to: geometry.screen.frame.size)
        self.geometry = geometry
        let canvas = geometry.canvasRect
        let expanded = geometry.expandedRect
        let collapsed = geometry.collapsedRect
        panel.setFrame(canvas, display: true)
        model.collapsedLocal = CGRect(x: collapsed.minX - canvas.minX,
                                      y: canvas.maxY - collapsed.maxY,
                                      width: collapsed.width, height: collapsed.height)
        model.expandedLocal = CGRect(x: expanded.minX - canvas.minX,
                                     y: canvas.maxY - expanded.maxY,
                                     width: expanded.width, height: expanded.height)
        hover.update(hotZone: geometry.hoverHotZone, islandZone: expanded)
        hover.setExpanded(isExpanded)
        panel.ignoresMouseEvents = !isExpanded || !expanded.contains(NSEvent.mouseLocation)
    }

    // MARK: - Expand / collapse

    private func expand() {
        guard !isExpanded, let panel, let geometry else { return }
        isExpanded = true
        panel.ignoresMouseEvents = !geometry.expandedRect.contains(NSEvent.mouseLocation)
        panel.allowsKey = true
        model.isExpanded = true
        hover.setExpanded(true)
        animate(to: 1, curve: .open)
    }

    private func collapse() {
        guard isExpanded, let panel else { return }
        isExpanded = false
        panel.ignoresMouseEvents = true
        panel.allowsKey = false
        panel.makeFirstResponder(nil)
        model.isExpanded = false
        hover.setExpanded(false)
        animate(to: 0, curve: .close)

        if let previousApp, NSApp.isActive {
            previousApp.activate(options: [])
        }
        previousApp = nil
    }

    private func animate(to target: CGFloat, curve: MotionCurve) {
        if NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) {
                model.widthProgress = target
                model.heightProgress = target
                model.contentProgress = target
            }
            return
        }

        withAnimation(curve.surface) {
            model.widthProgress = target
            model.heightProgress = target
        }
        withAnimation(curve.content) {
            model.contentProgress = target
        }
    }

    // MARK: - Logging

    private func logGeometry() {
        guard let geometry else { return }
        let n = geometry.notchRect
        let c = geometry.canvasRect
        NSLog(
            "[Mattch] notch=%.1fx%.1f @ (%.1f, %.1f) · canvas=%.1fx%.1f @ (%.1f, %.1f)",
            n.width, n.height, n.minX, n.minY,
            c.width, c.height, c.minX, c.minY
        )
    }
}
