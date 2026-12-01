import SwiftUI

struct NowPlayingPane: View {
    @ObservedObject var music: NowPlayingModel

    var body: some View {
        VStack(spacing: 14) {
            if let track = music.track {
                HStack(spacing: 16) {
                    artwork
                    VStack(alignment: .leading, spacing: 5) {
                        Text(track.title ?? "Unknown track")
                            .font(.system(size: 16, weight: .semibold)).lineLimit(2)
                        Text(track.artist ?? "Unknown artist")
                            .font(.system(size: 12)).foregroundStyle(.secondary).lineLimit(1)
                        if let album = track.album, !album.isEmpty {
                            Text(album).font(.system(size: 11)).foregroundStyle(.tertiary).lineLimit(1)
                        }
                    }
                    Spacer(minLength: 0)
                }
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    let elapsed = track.elapsed(at: context.date)
                    VStack(spacing: 5) {
                        ProgressView(value: elapsed, total: max(1, track.duration))
                            .tint(.white.opacity(0.7))
                            .accessibilityLabel("Playback progress")
                        HStack {
                            Text(time(elapsed))
                            Spacer()
                            Text(time(track.duration))
                        }
                        .font(.system(size: 10)).monospacedDigit().foregroundStyle(.secondary)
                    }
                }
                .opacity(track.duration > 0 ? 1 : 0)
                HStack(spacing: 30) {
                    transport("backward.fill", label: "Previous track", command: 5)
                    transport(track.playing == true ? "pause.fill" : "play.fill",
                              label: track.playing == true ? "Pause" : "Play", command: 2)
                    transport("forward.fill", label: "Next track", command: 4)
                }
                .font(.system(size: 22))
            } else {
                Spacer(minLength: 0)
                Image(systemName: "music.note").font(.system(size: 32, weight: .light)).foregroundStyle(.secondary)
                Text("Nothing playing").font(.system(size: 15, weight: .medium))
                Text("Play something in Music, Spotify or a supported browser.")
                    .font(.system(size: 12)).foregroundStyle(.secondary).multilineTextAlignment(.center)
                Spacer(minLength: 0)
            }
            if let error = music.error {
                Text(error).font(.system(size: 11)).foregroundStyle(.secondary)
                Button("Reconnect") { music.reconnect() }.controlSize(.small)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        .environment(\.colorScheme, .dark)
    }

    private var artwork: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10).fill(.white.opacity(0.07))
            if let image = music.artwork {
                Image(nsImage: image).resizable().scaledToFill()
            } else {
                Image(systemName: "music.note").font(.system(size: 28)).foregroundStyle(.secondary)
            }
        }
        .frame(width: 88, height: 88)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .accessibilityHidden(true)
    }

    private func transport(_ icon: String, label: String, command: Int) -> some View {
        Button { music.send(command) } label: {
            Image(systemName: icon).frame(width: 40, height: 36).contentShape(Rectangle())
        }
        .buttonStyle(.borderless).help(label).accessibilityLabel(label)
    }

    private func time(_ seconds: Double) -> String {
        let value = seconds.isFinite ? Int(max(0, min(seconds, 86_400_000))) : 0
        return String(format: "%d:%02d", value / 60, value % 60)
    }
}
