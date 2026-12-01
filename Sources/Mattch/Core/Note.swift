import Foundation

struct Note: Identifiable, Equatable {
    let id: String
    var body: String
    let createdAt: Date
    var updatedAt: Date

    var isEmpty: Bool {
        body.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// Single-line preview for the recent list.
    var preview: String {
        let flattened = body
            .replacingOccurrences(of: "\n", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return flattened.isEmpty ? "Empty note" : flattened
    }
}
