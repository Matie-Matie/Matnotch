import AppKit
import SwiftUI
import UniformTypeIdentifiers
import ImageIO

/// A temporary shelf of file references. Originals are never moved or deleted.
final class ShelfModel: ObservableObject {
    @Published private(set) var files: [URL] = []
    @Published var targeted = false

    func add(_ url: URL) {
        guard url.isFileURL else { return }
        let file = url.standardizedFileURL
        guard !files.contains(file) else { return }
        withAnimation(ShelfMotion.change) { files.append(file) }
    }

    func remove(_ url: URL) {
        withAnimation(ShelfMotion.change) { files.removeAll { $0 == url } }
    }
}

struct ShelfPane: View {
    @ObservedObject var shelf: ShelfModel
    var onSizing: () -> Void = {}
    var showsHeader = true

    private var images: [URL] { shelf.files.filter { $0.isShelfImage } }
    private var otherFiles: [URL] { shelf.files.filter { !$0.isShelfImage } }

    var body: some View {
        VStack(spacing: 0) {
            if showsHeader {
            HStack(alignment: .firstTextBaseline) {
                Text("Shelf")
                    .font(.system(size: 17, weight: .semibold))
                Spacer()
                Text(shelf.files.count == 1 ? "1 item" : "\(shelf.files.count) items")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                Button(action: onSizing) {
                    Image(systemName: "gearshape")
                }
                .buttonStyle(.borderless)
                .help("Customize Mattch size")
                .accessibilityLabel("Customize Mattch size")
            }
            .padding(.horizontal, 8)
            .padding(.bottom, 14)
            }

            if shelf.files.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "tray")
                        .font(.system(size: 34, weight: .light))
                        .foregroundStyle(.tertiary)
                        .padding(.bottom, 4)
                    Text(shelf.targeted ? "Drop to add" : "Drop files here")
                        .font(.system(size: 15, weight: .medium))
                    Text("Drag them out whenever you need them.")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 8) {
                        if !images.isEmpty {
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 138), spacing: 10)], spacing: 12) {
                                ForEach(images, id: \.self) { url in
                                    ShelfImageTile(url: url, onRemove: { shelf.remove(url) })
                                }
                            }
                            .padding(.horizontal, 8)
                        }
                        ForEach(otherFiles, id: \.self) { url in
                            ShelfFileRow(url: url, onRemove: { shelf.remove(url) })
                        }
                    }
                }
                .scrollIndicators(.automatic)
            }

            HStack(spacing: 5) {
                Image(systemName: "clock")
                Text("Kept until you quit Mattch")
                Spacer()
            }
            .font(.system(size: 10))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 8)
            .padding(.top, 12)
        }
        .padding(.horizontal, 8)
        .padding(.bottom, 6)
        .background {
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.accentColor.opacity(shelf.targeted ? 0.12 : 0))
                .overlay {
                    RoundedRectangle(cornerRadius: 16)
                        .strokeBorder(Color.accentColor.opacity(shelf.targeted ? 0.65 : 0), lineWidth: 2)
                }
                .allowsHitTesting(false)
        }
        .animation(ShelfMotion.change, value: shelf.targeted)
        .background(ShelfDropTarget(shelf: shelf))
        .environment(\.colorScheme, .dark)
    }
}

private extension URL {
    var isShelfImage: Bool {
        UTType(filenameExtension: pathExtension)?.conforms(to: .image) == true
    }
}

private struct ShelfImageTile: View {
    let url: URL
    let onRemove: () -> Void
    @StateObject private var preview = ShelfThumbnail()

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ZStack {
                RoundedRectangle(cornerRadius: 8).fill(.white.opacity(0.07))
                if let image = preview.image {
                    Image(nsImage: image)
                        .resizable()
                        .scaledToFit()
                        .padding(4)
                } else {
                    Image(nsImage: NSWorkspace.shared.icon(forFile: url.path))
                        .resizable().scaledToFit().frame(width: 32, height: 32)
                }
            }
            .frame(height: 96)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay {
                RoundedRectangle(cornerRadius: 8).strokeBorder(.white.opacity(0.12))
            }
            .overlay(alignment: .topTrailing) {
                Button(action: onRemove) {
                    Image(systemName: "xmark")
                        .font(.system(size: 9, weight: .semibold))
                        .frame(width: 24, height: 24)
                        .background(.regularMaterial, in: Circle())
                }
                .buttonStyle(.plain)
                .padding(5)
                .help("Remove from shelf")
                .accessibilityLabel("Remove \(url.lastPathComponent) from shelf")
            }
            Text(url.lastPathComponent)
                .font(.system(size: 11))
                .lineLimit(1)
                .truncationMode(.middle)
                .padding(.horizontal, 2)
        }
        .contentShape(Rectangle())
        .help(url.lastPathComponent)
        .onAppear { preview.load(url) }
        .modifier(ShelfArrival())
        .onDrag { NSItemProvider(object: url as NSURL) } preview: {
            ShelfDragPreview(url: url, image: preview.image)
        }
        .contextMenu {
            Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting([url]) }
            Divider()
            Button("Remove from Shelf", action: onRemove)
        }
    }
}

/// Decode a bounded preview off the UI thread, never a full-resolution screenshot.
private final class ShelfThumbnail: ObservableObject {
    @Published var image: NSImage?
    private var started = false

    func load(_ url: URL) {
        guard !started else { return }
        started = true
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
                  let thumbnail = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                    kCGImageSourceCreateThumbnailFromImageAlways: true,
                    kCGImageSourceCreateThumbnailWithTransform: true,
                    kCGImageSourceThumbnailMaxPixelSize: 480,
                    kCGImageSourceShouldCacheImmediately: true
                  ] as CFDictionary) else { return }
            DispatchQueue.main.async {
                self?.image = NSImage(cgImage: thumbnail, size: .zero)
            }
        }
    }
}

private struct ShelfFileRow: View {
    let url: URL
    let onRemove: () -> Void
    @StateObject private var interaction = RowInteraction()

    var body: some View {
        HStack(spacing: 10) {
            Image(nsImage: NSWorkspace.shared.icon(forFile: url.path))
                .resizable()
                .frame(width: 32, height: 32)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(url.lastPathComponent)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Text(url.deletingLastPathComponent().lastPathComponent)
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
            Button {
                NSWorkspace.shared.activateFileViewerSelecting([url])
            } label: {
                Image(systemName: "magnifyingglass")
                    .frame(width: 22, height: 22)
            }
            .help("Show in Finder")
            .accessibilityLabel("Show \(url.lastPathComponent) in Finder")
            Button(action: onRemove) {
                Image(systemName: "xmark")
                    .frame(width: 22, height: 22)
            }
            .help("Remove from shelf")
            .accessibilityLabel("Remove \(url.lastPathComponent) from shelf")
        }
        .buttonStyle(.borderless)
        .controlSize(.small)
        .tint(.secondary)
        .padding(.horizontal, 8)
        .padding(.vertical, 7)
        .background(.white.opacity(interaction.hovered ? 0.09 : 0),
                    in: RoundedRectangle(cornerRadius: 8))
        .contentShape(RoundedRectangle(cornerRadius: 8))
        .onHover { interaction.hovered = $0 }
        .modifier(ShelfArrival())
        .onDrag { NSItemProvider(object: url as NSURL) } preview: {
            ShelfDragPreview(url: url, image: nil)
        }
        .contextMenu {
            Button("Show in Finder") {
                NSWorkspace.shared.activateFileViewerSelecting([url])
            }
            Divider()
            Button("Remove from Shelf", action: onRemove)
        }
    }
}

private enum ShelfMotion {
    static var change: Animation {
        NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
            ? .easeOut(duration: 0.12)
            : .spring(duration: 0.24, bounce: 0)
    }
}

private struct ShelfArrival: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @StateObject private var state = ArrivalState()

    func body(content: Content) -> some View {
        content
            .opacity(state.visible ? 1 : 0)
            .scaleEffect(state.visible || reduceMotion ? 1 : 0.96)
            .offset(y: state.visible || reduceMotion ? 0 : 6)
            .onAppear {
                withAnimation(ShelfMotion.change) { state.visible = true }
            }
    }
}

private final class ArrivalState: ObservableObject {
    @Published var visible = false
}

/// The system animates this raised preview into the drag and back on cancellation.
private struct ShelfDragPreview: View {
    let url: URL
    let image: NSImage?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 6) {
            if let image {
                Image(nsImage: image)
                    .resizable().scaledToFit()
                    .frame(width: 140, height: 90)
            } else {
                Image(nsImage: NSWorkspace.shared.icon(forFile: url.path))
                    .resizable().frame(width: 44, height: 44)
            }
            Text(url.lastPathComponent)
                .font(.system(size: 11, weight: .medium))
                .lineLimit(1).truncationMode(.middle)
                .frame(maxWidth: 140)
        }
        .padding(10)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(.white.opacity(0.18)))
        .rotationEffect(.degrees(reduceMotion ? 0 : -2))
        .scaleEffect(reduceMotion ? 1 : 1.04)
        .shadow(color: .black.opacity(0.3), radius: 12, y: 6)
        .environment(\.colorScheme, .dark)
    }
}

private final class RowInteraction: ObservableObject {
    @Published var hovered = false
}

/// AppKit handles Finder file promises, including macOS screenshot thumbnails.
struct ShelfDropTarget: NSViewRepresentable {
    let shelf: ShelfModel
    var onAccepted: () -> Void = {}

    func makeNSView(context: Context) -> Receiver {
        let view = Receiver()
        view.shelf = shelf
        view.onAccepted = onAccepted
        view.registerForDraggedTypes(
            [.fileURL, .png, .tiff] + NSFilePromiseReceiver.readableDraggedTypes.map {
                NSPasteboard.PasteboardType($0)
            }
        )
        return view
    }

    func updateNSView(_ nsView: Receiver, context: Context) {
        nsView.shelf = shelf
        nsView.onAccepted = onAccepted
    }

    final class Receiver: NSView {
        var shelf: ShelfModel?
        var onAccepted: () -> Void = {}
        private let queue = OperationQueue()

        override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
            shelf?.targeted = true
            return .copy
        }

        override func draggingExited(_ sender: NSDraggingInfo?) { shelf?.targeted = false }
        override func draggingEnded(_ sender: NSDraggingInfo) { shelf?.targeted = false }
        override func prepareForDragOperation(_ sender: NSDraggingInfo) -> Bool { true }

        override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
            shelf?.targeted = false
            let pasteboard = sender.draggingPasteboard
            let destination = FileManager.default.temporaryDirectory
                .appendingPathComponent("MattchShelf", isDirectory: true)
                .appendingPathComponent(UUID().uuidString, isDirectory: true)
            do {
                try FileManager.default.createDirectory(at: destination, withIntermediateDirectories: true)
            } catch { return false }

            if let promises = pasteboard.readObjects(forClasses: [NSFilePromiseReceiver.self])
                as? [NSFilePromiseReceiver], !promises.isEmpty {
                for promise in promises {
                    promise.receivePromisedFiles(atDestination: destination, options: [:],
                                                 operationQueue: queue) { [weak self] url, error in
                        guard error == nil else { return }
                        DispatchQueue.main.async { self?.shelf?.add(url) }
                    }
                }
                onAccepted()
                return true
            }
            if let urls = pasteboard.readObjects(forClasses: [NSURL.self],
                options: [.urlReadingFileURLsOnly: true]) as? [URL], !urls.isEmpty {
                urls.forEach { shelf?.add($0) }
                onAccepted()
                return true
            }
            if let image = NSImage(pasteboard: pasteboard),
               let tiff = image.tiffRepresentation,
               let bitmap = NSBitmapImageRep(data: tiff),
               let png = bitmap.representation(using: .png, properties: [:]) {
                let url = destination.appendingPathComponent("Screenshot.png")
                do {
                    try png.write(to: url, options: .atomic)
                    shelf?.add(url)
                    onAccepted()
                    return true
                } catch { return false }
            }
            return false
        }
    }
}
