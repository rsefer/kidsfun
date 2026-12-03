import SwiftUI

/// Trace a big letter or number with a finger. The path lights up as it's followed; lifting off, or wandering away,
/// just pauses it. "Show me" draws the strokes in order. Apple TV has no touch, so there it plays the demo instead.
struct TracingGame: View {
    @Environment(Speaker.self) private var speaker
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var deck = GameDeck(TraceGlyph.all.map(\.character))
    @State private var glyph: TraceGlyph?
    @State private var strokeIndex = 0
    @State private var progress = 0.0
    @State private var demo: Demo?
    @State private var demoTask: Task<Void, Never>?

    /// Margin around the glyph inside the board, as a fraction of its side, so thick strokes never touch the edge.
    private static let inset = 0.05

    private struct Demo {
        var stroke: Int
        var fraction: Double
    }

    #if os(tvOS)
    private let maxBoardSide: CGFloat = 560
    private let canTrace = false
    #else
    private let maxBoardSide: CGFloat = 480
    private let canTrace = true
    #endif

    private var isComplete: Bool {
        glyph.map { strokeIndex >= $0.strokes.count } ?? false
    }

    var body: some View {
        VStack(spacing: 24) {
            Spacer(minLength: 64)
            if let glyph {
                Text(canTrace ? "Trace \(String(glyph.character))" : "Watch \(String(glyph.character))")
                    .font(.gameWord)
                    .lineLimit(1)
                board(for: glyph)
                    .frame(maxWidth: maxBoardSide)
            }
            Spacer()
            HStack(spacing: 40) {
                GameNextButton(systemImage: "play.fill", label: "Show me", action: playDemo)
                GameNextButton(action: advance)
            }
        }
        .padding(PlatformMetrics.screenPadding)
        .task {
            if glyph == nil { advance() }
        }
        .task(id: glyph?.character) {
            guard let glyph else { return }
            await speaker.say(glyph.spokenName)
            if !canTrace { playDemo() }
        }
        .onDisappear { demoTask?.cancel() }
    }

    private func board(for glyph: TraceGlyph) -> some View {
        GeometryReader { proxy in
            let side = min(proxy.size.width, proxy.size.height)
            let lineWidth = side * 0.12
            let style = StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round)
            ZStack {
                ForEach(glyph.strokes.indices, id: \.self) { index in
                    TraceStrokeShape(stroke: glyph.strokes[index], inset: Self.inset).stroke(Color.indigo.opacity(0.16), style: style)
                }
                ForEach(0..<min(strokeIndex, glyph.strokes.count), id: \.self) { index in
                    TraceStrokeShape(stroke: glyph.strokes[index], inset: Self.inset).stroke(Color.teal.opacity(0.85), style: style)
                }
                if strokeIndex < glyph.strokes.count {
                    let stroke = glyph.strokes[strokeIndex]
                    TraceStrokeShape(stroke: stroke, inset: Self.inset)
                        .trim(from: 0, to: stroke.length > 0 ? progress / stroke.length : 0)
                        .stroke(Color.teal.opacity(0.85), style: style)
                    if demo == nil {
                        startMarker(for: stroke, number: strokeIndex + 1, of: glyph.strokes.count, side: side)
                    }
                }
                if let demo {
                    ForEach(0..<demo.stroke, id: \.self) { index in
                        TraceStrokeShape(stroke: glyph.strokes[index], inset: Self.inset).stroke(Color.orange.opacity(0.8), style: style)
                    }
                    TraceStrokeShape(stroke: glyph.strokes[demo.stroke], inset: Self.inset)
                        .trim(from: 0, to: demo.fraction)
                        .stroke(Color.orange.opacity(0.8), style: style)
                }
            }
            .frame(width: side, height: side)
            .background(.background.secondary, in: .rect(cornerRadius: PlatformMetrics.cardCornerRadius * 1.5))
            .contentShape(.rect)
            #if !os(tvOS)
            .gesture(DragGesture(minimumDistance: 0).onChanged { value in
                let scale = 1 - 2 * Self.inset
                trace(at: CGPoint(x: (value.location.x / side - Self.inset) / scale, y: (value.location.y / side - Self.inset) / scale), in: glyph)
            })
            #endif
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityElement()
        .accessibilityLabel(Text(glyph.isNumber ? "Number \(String(glyph.character))" : "Letter \(String(glyph.character))"))
        .accessibilityHint("Trace it with a finger")
        .accessibilityAction(named: "Finish tracing") { finish(glyph) }
    }

    private func startMarker(for stroke: TraceStroke, number: Int, of total: Int, side: CGFloat) -> some View {
        Circle()
            .fill(Color.green.opacity(0.75))
            .frame(width: side * 0.11, height: side * 0.11)
            .overlay {
                if total > 1 {
                    Text("\(number)")
                        .font(.system(size: side * 0.07, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                }
            }
            .position(x: side * (Self.inset + stroke.start.x * (1 - 2 * Self.inset)), y: side * (Self.inset + stroke.start.y * (1 - 2 * Self.inset)))
    }

    private func trace(at point: CGPoint, in glyph: TraceGlyph) {
        guard strokeIndex < glyph.strokes.count else { return }
        let stroke = glyph.strokes[strokeIndex]
        progress = stroke.advance(from: progress, touch: point)
        guard stroke.isComplete(progress) else { return }
        strokeIndex += 1
        progress = 0
        if strokeIndex >= glyph.strokes.count { finish(glyph) }
    }

    private func finish(_ glyph: TraceGlyph) {
        demoTask?.cancel()
        demo = nil
        strokeIndex = glyph.strokes.count
        progress = 0
        Task { await speaker.say(glyph.spokenName) }
    }

    private func playDemo() {
        demoTask?.cancel()
        guard let glyph else { return }
        demoTask = Task {
            for (index, stroke) in glyph.strokes.enumerated() {
                let duration = max(stroke.length * 2.2, 0.4)
                demo = Demo(stroke: index, fraction: 0)
                withAnimation(reduceMotion ? nil : .linear(duration: duration)) {
                    demo?.fraction = 1
                }
                try? await Task.sleep(for: .seconds(duration + 0.25))
                if Task.isCancelled { return }
            }
            demo = nil
        }
    }

    private func advance() {
        demoTask?.cancel()
        demo = nil
        strokeIndex = 0
        progress = 0
        guard let next = deck.next() else { return }
        glyph = TraceGlyph.all.first { $0.character == next }
    }
}

/// A stroke's skeleton drawn into whatever square it's given.
nonisolated private struct TraceStrokeShape: Shape {
    let stroke: TraceStroke
    let inset: Double

    func path(in rect: CGRect) -> Path {
        let rect = rect.insetBy(dx: rect.width * inset, dy: rect.height * inset)
        var path = Path()
        for (index, point) in stroke.points.enumerated() {
            let scaled = CGPoint(x: rect.minX + point.x * rect.width, y: rect.minY + point.y * rect.height)
            if index == 0 {
                path.move(to: scaled)
            } else {
                path.addLine(to: scaled)
            }
        }
        return path
    }
}
