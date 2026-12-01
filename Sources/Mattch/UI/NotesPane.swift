import SwiftUI

/// Notes pane: one active draft with debounced autosave, plus recent notes.
struct NotesPane: View {
    @ObservedObject var notes: NotesViewModel
    var onEscape: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            header
            editor
            statusLine
            recentList
        }
    }

    // MARK: - Pieces

    private var header: some View {
        HStack(spacing: 8) {
            Text("SCRATCHPAD")
                .font(.system(size: 9.5, weight: .bold))
                .tracking(1.2)
                .foregroundStyle(.white.opacity(0.38))

            Spacer(minLength: 0)

            Button {
                notes.newNote()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "plus")
                        .font(.system(size: 10, weight: .bold))
                    Text("New")
                        .font(.system(size: 11, weight: .semibold))
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(Capsule().fill(Color.white.opacity(0.07)))
                .foregroundStyle(.white.opacity(0.72))
            }
            .buttonStyle(.plain)
        }
    }

    private var editor: some View {
        NoteEditor(
            text: $notes.draft,
            focusToken: notes.focusRequest,
            onCommandReturn: { notes.commitNow() },
            onEscape: onEscape
        )
        .padding(8)
        .frame(height: 108)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.white.opacity(0.055))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        )
        .overlay(alignment: .topLeading) {
            if notes.draft.isEmpty {
                Text("Jot something down…")
                    .font(.system(size: 13))
                    .foregroundStyle(.white.opacity(0.24))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 14)
                    .allowsHitTesting(false)
            }
        }
    }

    private var statusLine: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(notes.isDirty ? MattchTheme.accent.opacity(0.9) : Color.white.opacity(0.18))
                .frame(width: 5, height: 5)
            Text(notes.isDirty ? "Saving…" : "Saved")
                .font(.system(size: 9.5, weight: .medium))
                .foregroundStyle(.white.opacity(0.34))

            Spacer(minLength: 0)

            Text("⌘↩ save · esc close")
                .font(.system(size: 9.5))
                .foregroundStyle(.white.opacity(0.24))
        }
        .padding(.horizontal, 2)
    }

    private var recentList: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("RECENT")
                .font(.system(size: 9.5, weight: .bold))
                .tracking(1.2)
                .foregroundStyle(.white.opacity(0.3))
                .padding(.bottom, 1)

            if notes.notes.isEmpty {
                Text("Notes you save will show up here.")
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.28))
                    .padding(.top, 4)
            } else {
                ScrollView {
                    LazyVStack(spacing: 2) {
                        ForEach(notes.notes) { note in
                            row(for: note)
                        }
                    }
                }
                .scrollIndicators(.never)
            }
        }
        .frame(maxHeight: .infinity, alignment: .top)
    }

    private func row(for note: Note) -> some View {
        HStack(spacing: 8) {
            Button {
                notes.select(id: note.id)
            } label: {
                HStack(spacing: 8) {
                    Text(note.preview)
                        .font(.system(size: 11.5))
                        .lineLimit(1)
                        .foregroundStyle(
                            note.id == notes.activeID
                                ? MattchTheme.accent.opacity(0.95)
                                : Color.white.opacity(0.62)
                        )
                    Spacer(minLength: 4)
                    Text(relative(note.updatedAt))
                        .font(.system(size: 9.5))
                        .foregroundStyle(.white.opacity(0.28))
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button {
                notes.delete(id: note.id)
            } label: {
                Image(systemName: "trash")
                    .font(.system(size: 9.5))
                    .foregroundStyle(.white.opacity(0.25))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(note.id == notes.activeID ? Color.white.opacity(0.05) : Color.clear)
        )
    }

    private func relative(_ date: Date) -> String {
        let seconds = max(0, Date().timeIntervalSince(date))
        if seconds < 60 { return "now" }
        if seconds < 3600 { return "\(Int(seconds / 60))m" }
        if seconds < 86_400 { return "\(Int(seconds / 3600))h" }
        return "\(Int(seconds / 86_400))d"
    }
}
