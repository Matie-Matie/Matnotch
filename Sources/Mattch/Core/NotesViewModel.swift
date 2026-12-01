import Foundation
import SwiftUI

/// Backs the Notes pane: one active draft with debounced autosave, plus the
/// recent-notes list.
final class NotesViewModel: ObservableObject {
    @Published private(set) var notes: [Note] = []
    @Published var draft: String = "" {
        didSet { scheduleSave() }
    }
    @Published private(set) var activeID: String?
    /// Incremented when something external wants the editor focused.
    @Published var focusRequest: Int = 0
    /// Shown next to the editor: "Draft" / "Saved".
    @Published private(set) var isDirty = false

    private let store: Store?
    private var saveWork: DispatchWorkItem?
    private var isLoading = false
    private let debounce: TimeInterval = 0.45

    init(store: Store?) {
        self.store = store
        reload()
        restoreLast()
    }

    // MARK: - Actions

    func newNote() {
        commitNow()
        isLoading = true
        draft = ""
        activeID = nil
        isDirty = false
        isLoading = false
        focusRequest += 1
    }

    func select(id: String) {
        guard id != activeID else {
            focusRequest += 1
            return
        }
        commitNow()
        guard let note = notes.first(where: { $0.id == id }) else { return }
        isLoading = true
        draft = note.body
        activeID = note.id
        isDirty = false
        isLoading = false
        focusRequest += 1
    }

    func delete(id: String) {
        store?.deleteNote(id: id)
        if id == activeID {
            isLoading = true
            draft = ""
            activeID = nil
            isDirty = false
            isLoading = false
        }
        reload()
    }

    func commitNow() {
        saveWork?.cancel()
        saveWork = nil
        save()
    }

    // MARK: - Saving

    private func scheduleSave() {
        guard !isLoading else { return }
        isDirty = true
        saveWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            self?.saveWork = nil
            self?.save()
        }
        saveWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + debounce, execute: work)
    }

    private func save() {
        guard let store else { return }
        let body = draft
        let trimmed = body.trimmingCharacters(in: .whitespacesAndNewlines)

        if trimmed.isEmpty {
            // Don't persist empty drafts; drop a note that was emptied.
            if let activeID {
                store.deleteNote(id: activeID)
                self.activeID = nil
                reload()
            }
            isDirty = false
            return
        }

        let now = Date()
        let id = activeID ?? UUID().uuidString
        let createdAt = notes.first(where: { $0.id == id })?.createdAt ?? now

        store.upsert(Note(id: id, body: body, createdAt: createdAt, updatedAt: now))
        activeID = id
        isDirty = false
        reload()
    }

    private func reload() {
        notes = store?.recentNotes(limit: 20) ?? []
    }

    /// Reopen with the most recent note in the editor, so the notch shows what
    /// you last wrote instead of a blank page.
    private func restoreLast() {
        guard let last = notes.first else { return }
        isLoading = true
        activeID = last.id
        draft = last.body
        isDirty = false
        isLoading = false
    }
}
