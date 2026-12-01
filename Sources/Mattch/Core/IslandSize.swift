import AppKit
import SwiftUI

final class IslandSize: ObservableObject {
    static let defaultWidth = 560.0
    static let defaultHeight = 384.0
    static let widthRange = 400.0...820.0
    static let heightRange = 300.0...650.0

    @Published var width: Double { didSet { save() } }
    @Published var height: Double { didSet { save() } }
    var onChange: (() -> Void)?
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        width = Self.clamp(defaults.object(forKey: "islandWidth") as? Double ?? Self.defaultWidth,
                           to: Self.widthRange, fallback: Self.defaultWidth)
        height = Self.clamp(defaults.object(forKey: "islandHeight") as? Double ?? Self.defaultHeight,
                            to: Self.heightRange, fallback: Self.defaultHeight)
    }

    static func clamp(_ value: Double, to range: ClosedRange<Double>, fallback: Double) -> Double {
        value.isFinite ? min(range.upperBound, max(range.lowerBound, value)) : fallback
    }

    func reset() {
        width = Self.defaultWidth
        height = Self.defaultHeight
    }

    func fitted(to screen: CGSize) -> CGSize {
        CGSize(width: min(Self.clamp(width, to: Self.widthRange, fallback: Self.defaultWidth),
                          max(1, screen.width - 64)),
               height: min(Self.clamp(height, to: Self.heightRange, fallback: Self.defaultHeight),
                           max(1, screen.height - 48)))
    }

    private func save() {
        defaults.set(width, forKey: "islandWidth")
        defaults.set(height, forKey: "islandHeight")
        onChange?()
    }
}

struct IslandSizeSettings: View {
    @ObservedObject var size: IslandSize
    var onDone: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            Text("Mattch size").font(.title2.weight(.semibold))
            Text("Adjust the expanded shelf. Changes are saved automatically.")
                .font(.callout).foregroundStyle(.secondary)
            control("Width", value: $size.width, range: IslandSize.widthRange)
            control("Height", value: $size.height, range: IslandSize.heightRange)
            HStack {
                Button("Reset to Default") { size.reset() }
                Spacer()
                Button("Done", action: onDone)
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .frame(width: 360)
    }

    private func control(_ title: String, value: Binding<Double>, range: ClosedRange<Double>) -> some View {
        VStack(spacing: 8) {
            HStack {
                Text(title)
                Spacer()
                Text("\(Int(value.wrappedValue)) pt")
                    .monospacedDigit().foregroundStyle(.secondary)
            }
            Slider(value: value, in: range, step: 1)
                .accessibilityLabel(title)
        }
    }
}
