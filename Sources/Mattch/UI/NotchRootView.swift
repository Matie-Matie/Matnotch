import SwiftUI

/// Phase 0 shell. Draws the island silhouette over the cutout so placement
/// can be verified at a glance. The accent stroke is temporary.
struct NotchRootView: View {
    var body: some View {
        ZStack {
            NotchShape(bottomRadius: 9)
                .fill(Color.black)

            NotchShape(bottomRadius: 9)
                .stroke(MattchTheme.accent.opacity(0.55), lineWidth: 1)
        }
        .ignoresSafeArea()
        .contextMenu {
            Button("Quit Mattch") {
                NSApp.terminate(nil)
            }
        }
    }
}

enum MattchTheme {
    /// Deep Dory green, bright enough to read against black.
    static let accent = Color(red: 0.15, green: 0.72, blue: 0.40)
}
