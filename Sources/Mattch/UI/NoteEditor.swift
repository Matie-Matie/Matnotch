import AppKit
import SwiftUI

/// Plain-text editor backed by NSTextView so we control colors, undo and focus
/// inside a borderless panel (SwiftUI's TextEditor fights the panel for focus).
struct NoteEditor: NSViewRepresentable {
    @Binding var text: String
    var focusToken: Int
    var onCommandReturn: (() -> Void)?
    var onEscape: (() -> Void)?

    func makeNSView(context: Context) -> NSScrollView {
        let scroll = NSTextView.scrollableTextView()
        scroll.drawsBackground = false
        scroll.backgroundColor = .clear
        scroll.borderType = .noBorder
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        scroll.scrollerStyle = .overlay

        if let tv = scroll.documentView as? NSTextView {
            tv.delegate = context.coordinator
            tv.isRichText = false
            tv.importsGraphics = false
            tv.allowsUndo = true
            tv.isAutomaticQuoteSubstitutionEnabled = false
            tv.isAutomaticDashSubstitutionEnabled = false
            tv.isAutomaticTextReplacementEnabled = false
            tv.isAutomaticSpellingCorrectionEnabled = false
            tv.font = .systemFont(ofSize: 13)
            tv.textColor = NSColor.white.withAlphaComponent(0.92)
            tv.insertionPointColor = NSColor(red: 0.15, green: 0.72, blue: 0.40, alpha: 1)
            tv.drawsBackground = false
            tv.textContainerInset = NSSize(width: 2, height: 6)
            tv.string = text
            context.coordinator.textView = tv
        }
        return scroll
    }

    func updateNSView(_ scroll: NSScrollView, context: Context) {
        context.coordinator.parent = self
        guard let tv = scroll.documentView as? NSTextView else { return }

        if tv.string != text {
            tv.string = text
        }

        if context.coordinator.lastFocusToken != focusToken {
            context.coordinator.lastFocusToken = focusToken
            DispatchQueue.main.async {
                guard let window = tv.window else { return }
                window.makeFirstResponder(tv)
            }
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    final class Coordinator: NSObject, NSTextViewDelegate {
        var parent: NoteEditor
        weak var textView: NSTextView?
        var lastFocusToken: Int

        init(_ parent: NoteEditor) {
            self.parent = parent
            self.lastFocusToken = parent.focusToken
        }

        func textDidChange(_ notification: Notification) {
            guard let tv = notification.object as? NSTextView else { return }
            parent.text = tv.string
        }

        func textView(_ textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
            if commandSelector == #selector(NSResponder.insertNewline(_:)),
               NSEvent.modifierFlags.contains(.command) {
                parent.onCommandReturn?()
                return true
            }
            if commandSelector == #selector(NSResponder.cancelOperation(_:)) {
                parent.onEscape?()
                return true
            }
            return false
        }
    }
}
