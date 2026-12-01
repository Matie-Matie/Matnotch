import SwiftUI

/// The island itself. The window is a fixed transparent canvas; this view
/// animates the silhouette and its contents with Apple's native curves.
struct NotchRootView: View {
    @ObservedObject var model: IslandModel
    @ObservedObject var shelf: ShelfModel
    @ObservedObject var music: NowPlayingModel
    var onEscape: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { geo in
            let shape = IslandShape(
                widthProgress: model.widthProgress,
                heightProgress: model.heightProgress,
                collapsed: model.collapsedLocal,
                expanded: model.expandedLocal
            )

            ZStack(alignment: .topLeading) {
                shape.fill(Color.black)

                compactMusic
                    .opacity(Double(1 - min(1, max(0, model.contentProgress))))
                    .allowsHitTesting(false)

                content
                    .frame(
                        width: model.expandedLocal.width,
                        height: model.expandedLocal.height,
                        alignment: .top
                    )
                    .offset(x: model.expandedLocal.minX, y: model.expandedLocal.minY)
                    .modifier(ShelfReveal(
                        progress: model.contentProgress,
                        reduceMotion: reduceMotion
                    ))
                    .frame(
                        width: geo.size.width,
                        height: geo.size.height,
                        alignment: .topLeading
                    )
                    .mask(shape.fill(Color.white))

                shape
                    .stroke(Color.white.opacity(0.07), lineWidth: 1)
            }
        }
        .ignoresSafeArea()
    }

    private var compactMusic: some View {
        Group {
            if music.track != nil {
                HStack {
                    Group {
                        if let image = music.artwork {
                            Image(nsImage: image).resizable().scaledToFill()
                        } else {
                            Image(systemName: "music.note").font(.system(size: 13))
                        }
                    }
                    .frame(width: 24, height: 24)
                    .clipShape(RoundedRectangle(cornerRadius: 5))
                    Spacer()
                    Image(systemName: music.track?.playing == true ? "waveform" : "pause.fill")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(.white.opacity(0.8))
                        .frame(width: 24, height: 24)
                }
                .padding(.horizontal, 8)
                .frame(width: model.collapsedLocal.width, height: model.collapsedLocal.height)
                .offset(x: model.collapsedLocal.minX, y: model.collapsedLocal.minY)
                .accessibilityLabel(music.track?.title ?? "Music")
            }
        }
    }

    private var content: some View {
        VStack(spacing: 12) {
            HStack {
                Picker("View", selection: $model.tab) {
                    Text("Music").tag(MattchTab.music)
                    Text(shelf.files.isEmpty ? "Shelf" : "Shelf (\(shelf.files.count))").tag(MattchTab.shelf)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 220)
                Spacer()
                Button { model.onShowSizing?() } label: { Image(systemName: "gearshape") }
                    .buttonStyle(.borderless)
                    .help("Customize Mattch size")
                    .accessibilityLabel("Customize Mattch size")
            }
            Group {
                if model.tab == .music {
                    NowPlayingPane(music: music)
                } else {
                    ShelfPane(shelf: shelf, showsHeader: false)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(.top, 44)
        .padding(.horizontal, 16)
        .padding(.bottom, 10)
        .background(ShelfDropTarget(shelf: shelf, onAccepted: { model.tab = .shelf }))
        .environment(\.colorScheme, .dark)
        .allowsHitTesting(model.contentProgress > 0.6)
    }


}

/// The original fade/scale reveal, with light transient blur and no drawer slide.
private struct ShelfReveal: AnimatableModifier {
    var progress: CGFloat
    let reduceMotion: Bool

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func body(content: Content) -> some View {
        let resolved = min(1, max(0, progress))
        content
            .blur(radius: reduceMotion ? 0 : 4 * (1 - resolved))
            .opacity(Double(resolved))
            .scaleEffect(reduceMotion ? 1 : 0.955 + 0.045 * resolved, anchor: .top)
    }
}

enum MattchTheme {
    /// Bright Dory-ish green that still reads on black.
    static let accent = Color(red: 0.15, green: 0.72, blue: 0.40)
}
