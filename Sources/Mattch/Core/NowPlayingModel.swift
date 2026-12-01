import AppKit
import Foundation

struct MediaTrack: Decodable, Equatable {
    let title: String?
    let artist: String?
    let album: String?
    let bundleIdentifier: String?
    let parentApplicationBundleIdentifier: String?
    let playing: Bool?
    let durationMicros: Double?
    let elapsedTimeMicros: Double?
    let timestampEpochMicros: Double?
    let playbackRate: Double?
    let artworkData: String?

    var duration: Double { max(0, (durationMicros ?? 0) / 1_000_000) }
    var isValid: Bool { !(title ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    func elapsed(at date: Date) -> Double {
        let elapsed = max(0, (elapsedTimeMicros ?? 0) / 1_000_000)
        let delta = playing == true ? max(0, date.timeIntervalSince1970 - (timestampEpochMicros.map { $0 / 1_000_000 } ?? date.timeIntervalSince1970)) * max(0, playbackRate ?? 1) : 0
        return min(duration, elapsed + delta)
    }
}

/// Newline framing is independent of pipe chunk boundaries (artwork can be large).
struct MediaLineBuffer {
    private var pending = Data()
    mutating func append(_ data: Data) -> [Data] {
        pending.append(data)
        var lines: [Data] = []
        while let end = pending.firstIndex(of: 10) {
            lines.append(Data(pending[..<end]))
            pending.removeSubrange(...end)
        }
        // Bound malformed output without retaining unbounded artwork data.
        if pending.count > 16 * 1024 * 1024 { pending.removeAll() }
        return lines
    }
}

final class NowPlayingModel: ObservableObject {
    @Published private(set) var track: MediaTrack?
    @Published private(set) var artwork: NSImage?
    @Published private(set) var error: String?
    var onAvailabilityChanged: (() -> Void)?
    private var process: Process?
    private var output: Pipe?
    private var errors: Pipe?
    private let reader = DispatchQueue(label: "Mattch.media-stream")
    private var buffer = MediaLineBuffer()
    private var commands: [UUID: Process] = [:]
    private var lastArtwork: String?
    private var generation = UUID()

    private var helper: (script: String, framework: String)? {
        guard let resources = Bundle.main.resourceURL else { return nil }
        let script = resources.appendingPathComponent("mediaremote-adapter.pl").path
        let framework = Bundle.main.bundleURL.appendingPathComponent("Contents/Frameworks/MediaRemoteAdapter.framework").path
        guard FileManager.default.fileExists(atPath: script),
              FileManager.default.fileExists(atPath: framework) else { return nil }
        return (script, framework)
    }

    func start() {
        guard process == nil else { return }
        guard let helper else { error = "Music detection is unavailable. Rebuild the Mattch app bundle."; return }
        error = nil
        let session = UUID()
        generation = session
        let child = Process()
        let out = Pipe()
        let err = Pipe()
        child.executableURL = URL(fileURLWithPath: "/usr/bin/perl")
        child.arguments = [helper.script, helper.framework, "stream", "--no-diff", "--micros", "--debounce=80"]
        child.standardOutput = out
        child.standardError = err
        // Consume stderr without logging media metadata or blocking the helper.
        err.fileHandleForReading.readabilityHandler = { handle in _ = handle.availableData }
        out.fileHandleForReading.readabilityHandler = { [weak self] handle in
            let data = handle.availableData
            guard !data.isEmpty else { return }
            self?.reader.async { [weak self] in
                guard let self else { return }
                for line in self.buffer.append(data) {
                    guard let envelope = try? JSONDecoder().decode(Envelope.self, from: line),
                          envelope.type == "data", !envelope.diff else { continue }
                    DispatchQueue.main.async { [weak self] in
                        guard let self, self.generation == session else { return }
                        self.apply(envelope.payload)
                    }
                }
            }
        }
        child.terminationHandler = { [weak self] child in
            DispatchQueue.main.async {
                guard let self, self.process === child else { return }
                self.stop()
                self.apply(nil)
                self.error = "Music detection stopped. Try reconnecting."
            }
        }
        process = child
        output = out
        errors = err
        do { try child.run() }
        catch {
            stop()
            self.error = "Music detection could not start. Try reconnecting."
        }
    }

    private struct Envelope: Decodable {
        let type: String
        let diff: Bool
        let payload: MediaTrack
    }

    private func apply(_ candidate: MediaTrack?) {
        let valid = candidate?.isValid == true ? candidate : nil
        let changed = (track == nil) != (valid == nil)
        track = valid
        if lastArtwork != valid?.artworkData {
            lastArtwork = valid?.artworkData
            artwork = valid?.artworkData.flatMap { Data(base64Encoded: $0) }.flatMap { NSImage(data: $0) }
        }
        if changed { onAvailabilityChanged?() }
    }

    /// Only user-initiated buttons send transport commands.
    func send(_ command: Int) {
        guard track != nil, let helper, [2, 4, 5].contains(command) else { return }
        let child = Process()
        let id = UUID()
        child.executableURL = URL(fileURLWithPath: "/usr/bin/perl")
        child.arguments = [helper.script, helper.framework, "send", String(command)]
        child.standardOutput = FileHandle.nullDevice
        child.standardError = FileHandle.nullDevice
        child.terminationHandler = { [weak self] child in
            DispatchQueue.main.async {
                guard let self, self.commands.removeValue(forKey: id) != nil else { return }
                if child.terminationStatus != 0 { self.error = "The player could not accept that control." }
            }
        }
        commands[id] = child
        do { try child.run() }
        catch { commands[id] = nil; self.error = "Could not send the playback control." }
    }

    func reconnect() {
        stop()
        start()
    }

    func stop() {
        generation = UUID()
        let child = process
        process = nil
        child?.terminationHandler = nil
        output?.fileHandleForReading.readabilityHandler = nil
        errors?.fileHandleForReading.readabilityHandler = nil
        if child?.isRunning == true { child?.terminate() }
        output = nil
        errors = nil
        reader.sync { buffer = MediaLineBuffer() }
        for command in commands.values where command.isRunning { command.terminate() }
        commands.removeAll()
    }

    deinit { stop() }
}
