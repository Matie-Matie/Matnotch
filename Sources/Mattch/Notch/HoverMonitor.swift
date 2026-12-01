import AppKit
import Foundation

/// Permission-free sampling; animation size never changes the opening target.
final class HoverMonitor {
    var onEnterHotZone: (() -> Void)?
    var onExitIsland: (() -> Void)?
    var onIslandPresenceChanged: ((Bool) -> Void)?

    private var timer: Timer?
    private var intent = HoverIntent()
    private var pointerInsideIsland = false

    func update(hotZone: CGRect, islandZone: CGRect) {
        intent = HoverIntent(hotZone: hotZone, islandZone: islandZone)
        setPointerInsideIsland(false)
    }

    func setExpanded(_ value: Bool) {
        intent.setExpanded(value, mouse: NSEvent.mouseLocation)
        setPointerInsideIsland(value && intent.islandZone.contains(NSEvent.mouseLocation))
    }

    func start() {
        guard timer == nil else { return }
        schedule()
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    private func schedule() {
        let mouse = NSEvent.mouseLocation
        let anchor = CGPoint(x: intent.hotZone.midX, y: intent.hotZone.maxY)
        let near = hypot(mouse.x - anchor.x, mouse.y - anchor.y) < 500
        let timer = Timer(timeInterval: intent.expanded || near ? 1.0 / 60 : 0.18,
                          repeats: false) { [weak self] _ in
            guard let self else { return }
            self.poll()
            self.schedule()
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func poll() {
        let mouse = NSEvent.mouseLocation
        if intent.expanded {
            // Exit grace must not capture clicks outside the visible island.
            setPointerInsideIsland(intent.islandZone.contains(mouse))
        }
        switch intent.sample(mouse: mouse, now: ProcessInfo.processInfo.systemUptime) {
        case .open: onEnterHotZone?()
        case .close: onExitIsland?()
        case nil: break
        }
    }

    private func setPointerInsideIsland(_ inside: Bool) {
        guard inside != pointerInsideIsland else { return }
        pointerInsideIsland = inside
        onIslandPresenceChanged?(inside)
    }
}
