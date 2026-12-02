import SwiftUI

/// The About page's hero header — the app icon, name, and version on a soft grouped-Form card —
/// with a hidden, replayable easter egg. Tap the icon five times and the whole header fills with
/// Matrix "digital rain"; tap anywhere on it while it's raining to switch it off and re-arm the
/// counter. The gag is purely decorative; only the version line (whose key lives elsewhere) is
/// localized.
struct AboutHeaderView: View {
    /// Rendered app version, e.g. "1.0 (1)".
    let version: String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var taps = 0
    @State private var matrixMode = false

    private static let cornerRadius: CGFloat = 8   // matches the grouped-Form section radius
    /// Phosphor green used for the whole wordmark, version, and credit while the rain is on — the
    /// product suffix drops its accent tint so the lockup reads as one uniform color over the rain.
    private static let phosphor = Color(red: 0.62, green: 1.0, blue: 0.62)

    // Rendered as a single grouped-Form row (see SettingsView.about), so the Section supplies the grey
    // card, width, and corner radius — identical to every other Settings tab. The Matrix easter egg is
    // a *live* `.background` (NOT a `listRowBackground`, which SwiftUI snapshots — that froze the rain):
    // a plain background keeps the Canvas mounted so `TimelineView(.animation)` actually ticks. It's
    // clipped to the card radius and only mounted while armed, so nothing redraws when the egg is off.
    var body: some View {
        content
            .frame(maxWidth: .infinity)
            .padding(.vertical, 20)
            .background {
                if matrixMode {
                    MatrixRainView().clipShape(.rect(cornerRadius: Self.cornerRadius))
                }
            }
            .overlay {
                // While it rains, a transparent catcher turns any tap into "stop".
                if matrixMode {
                    Color.clear.contentShape(.rect).onTapGesture { stop() }.accessibilityHidden(true)
                }
            }
            .onDisappear { stop() }
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.45), value: matrixMode)
    }

    private var content: some View {
        VStack(spacing: 12) {
            Button(action: registerTap) {
                icon
                    .frame(width: 84, height: 84)
                    .shadow(color: .green.opacity(matrixMode ? 0.7 : 0), radius: 14)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(matrixMode ? Text("Stop Matrix animation") : Text(verbatim: "CloakDrop"))

            VStack(spacing: 3) {
                Text(wordmark)
                    .font(.title2.weight(.semibold))
                    .accessibilityLabel(Text(verbatim: "CloakDrop"))
                    .accessibilityAddTraits(.isHeader)
                Text("Version \(version)")
                    .font(.callout)
                    .monospacedDigit()
                    .textSelection(.enabled)
                    .foregroundStyle(matrixMode ? Self.phosphor.opacity(0.85) : .secondary)
                Text("Created by Sumit Sahoo")
                    .font(.footnote)
                    .foregroundStyle(matrixMode ? Self.phosphor.opacity(0.7) : .secondary)
                    .padding(.top, 3)
            }
        }
    }

    /// One attributed string keeps the visual lockup and VoiceOver name together. Normally "Cloak"
    /// is primary and "Drop" is accent-tinted; while the rain is on, the whole wordmark goes phosphor
    /// green so it reads as one color over the digital rain.
    private var wordmark: AttributedString {
        var lead = AttributedString("Cloak")
        lead.foregroundColor = matrixMode ? Self.phosphor : Color.primary

        var suffix = AttributedString("Drop")
        suffix.foregroundColor = matrixMode ? Self.phosphor : .accentColor
        lead.append(suffix)
        return lead
    }

    // An appearance-matched export from AppIcon.icon, not
    // `NSApp.applicationIconImage` — which can lag a rebuilt icon through the OS icon cache.
    // Keeping a flattened copy here also makes the About header match the layered launcher.
    private var icon: some View {
        Image("AboutAppIcon").resizable().interpolation(.high)
    }

    // MARK: Easter egg

    private func registerTap() {
        if matrixMode { stop(); return }        // tapping the icon while it rains dismisses it
        taps += 1
        if taps >= 5 { matrixMode = true }      // five taps arms the rain
    }

    private func stop() {                        // switch it off and re-arm the counter
        matrixMode = false
        taps = 0
    }
}

/// Matrix-style "digital rain": per-column trails of glyphs falling down a black field, each with a
/// near-white head and a fading green tail. Drawn in one `Canvas` with no per-frame stored state —
/// every column's motion and every cell's glyph are a pure function of elapsed time via a hash, so
/// there's nothing to keep in sync between frames. Reduce Motion renders a single still frame.
struct MatrixRainView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Group {
            if reduceMotion {
                Canvas { context, size in
                    Self.draw(in: &context, size: size, time: 1.2)
                }
            } else {
                TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: scenePhase != .active)) { timeline in
                    Canvas { context, size in
                        Self.draw(in: &context, size: size,
                                  time: timeline.date.timeIntervalSinceReferenceDate)
                    }
                }
            }
        }
        .background(.black)
        .accessibilityHidden(true)
    }

    // MARK: Rendering

    private static let fontSize: CGFloat = 11
    private static let cell: CGFloat = 12
    private static let tail = 14
    private static let font = Font.system(size: fontSize, weight: .semibold, design: .monospaced)

    /// Half-width katakana (the canonical Matrix glyphs) plus digits.
    private static let glyphs: [String] = {
        let katakana = (0xFF66...0xFF9D).compactMap { UnicodeScalar($0).map(String.init) }
        let digits = (0...9).map(String.init)
        return katakana + digits
    }()

    private static func draw(in context: inout GraphicsContext, size: CGSize, time: TimeInterval) {
        let cols = max(1, Int(size.width / cell))
        let rows = max(1, Int(size.height / cell) + 1)
        let gap = 6.0
        let cycle = Double(rows) + Double(tail) + gap   // rows the head travels before repeating

        for col in 0..<cols {
            let speed = 6.0 + hash01(col, 1) * 16.0                    // rows per second
            let offset = hash01(col, 2) * cycle                       // desync the columns
            let head = (time * speed + offset).truncatingRemainder(dividingBy: cycle)

            for tailIndex in 0..<tail {
                let row = Int(head) - tailIndex
                guard row >= 0, row < rows else { continue }          // enters top, exits bottom

                let flicker = Int((time + hash01(col, row)) * 9)      // glyph swaps ~9×/sec, staggered
                let pick = Int(hash01(col &* 13, row &* 7, flicker) * Double(glyphs.count))
                let glyph = glyphs[pick % glyphs.count]

                let point = CGPoint(x: CGFloat(col) * cell + cell / 2,
                                    y: CGFloat(row) * cell + cell / 2)
                context.draw(Text(glyph).font(font).foregroundStyle(color(tailIndex)),
                             at: point, anchor: .center)
            }
        }
    }

    /// Head is a near-white green; the tail fades to a dim, translucent green.
    private static func color(_ tailIndex: Int) -> Color {
        if tailIndex == 0 { return Color(red: 0.80, green: 1.0, blue: 0.80) }
        let fade = 1.0 - Double(tailIndex) / Double(tail)             // 1 at the head → 0 at the end
        return Color(red: 0.05, green: 0.35 + 0.55 * fade, blue: 0.15)
            .opacity(0.15 + 0.85 * fade)
    }

    /// Stable hash in `[0, 1)` from up to three integers (FNV-1a style) — the single source of
    /// pseudo-randomness, which is what lets the whole animation be a pure function of time.
    private static func hash01(_ a: Int, _ b: Int = 0, _ c: Int = 0) -> Double {
        var h: UInt64 = 0xcbf2_9ce4_8422_2325
        for value in [a, b, c] {
            h = (h ^ UInt64(bitPattern: Int64(value))) &* 0x0000_0100_0000_01b3
        }
        h ^= h >> 29
        return Double(h % 1_000_000) / 1_000_000.0
    }
}
