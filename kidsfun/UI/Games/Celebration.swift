import Observation
import SwiftUI

/// Lets a game throw a burst of confetti and stars when the child gets something right. `GameContainer` owns it and
/// draws the bursts over the game; games just call `fire()`.
@MainActor
@Observable
final class Celebration {
    private(set) var count = 0

    func fire() {
        count += 1
    }
}

/// One bit of confetti: where it flies, how fast it spins, and what it looks like.
nonisolated struct ConfettiParticle: Equatable, Sendable {
    enum Shape: CaseIterable, Sendable {
        case star, circle, ribbon
    }

    /// Launch direction in radians, mostly upwards.
    let angle: Double
    /// Launch speed, as a fraction of the screen's size per second.
    let speed: Double
    let spin: Double
    let spinRate: Double
    /// Size as a fraction of the screen's shorter side.
    let size: Double
    let colorIndex: Int
    let shape: Shape

    static func burst(count: Int = 44, colors: Int, using generator: inout some RandomNumberGenerator) -> [ConfettiParticle] {
        (0..<count).map { _ in
            ConfettiParticle(
                angle: Double.random(in: (-0.92 * .pi)...(-0.08 * .pi), using: &generator),
                speed: Double.random(in: 0.55...1.25, using: &generator),
                spin: Double.random(in: 0...(2 * .pi), using: &generator),
                spinRate: Double.random(in: -6...6, using: &generator),
                size: Double.random(in: 0.022...0.045, using: &generator),
                colorIndex: Int.random(in: 0..<max(colors, 1), using: &generator),
                shape: Shape.allCases.randomElement(using: &generator) ?? .star
            )
        }
    }
}

extension View {
    /// Draws the celebration's bursts over this view. They never take taps and VoiceOver ignores them.
    func celebrating(_ celebration: Celebration) -> some View {
        modifier(CelebrationOverlay(celebration: celebration))
    }
}

private struct CelebrationOverlay: ViewModifier {
    let celebration: Celebration
    @State private var bursts: [Burst] = []
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private struct Burst: Identifiable {
        let id = UUID()
        let start = Date()
        let particles: [ConfettiParticle]
    }

    private static let lifetime: TimeInterval = 2.4

    func body(content: Content) -> some View {
        content
            .overlay {
                ZStack {
                    ForEach(bursts) { burst in
                        BurstView(start: burst.start, particles: burst.particles, lifetime: Self.lifetime, reduceMotion: reduceMotion)
                    }
                }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
            .onChange(of: celebration.count) {
                var generator = SystemRandomNumberGenerator()
                let burst = Burst(particles: ConfettiParticle.burst(colors: Theme.crayons.count, using: &generator))
                bursts.append(burst)
                Task {
                    try? await Task.sleep(for: .seconds(Self.lifetime + 0.2))
                    bursts.removeAll { $0.id == burst.id }
                }
            }
    }
}

private struct BurstView: View {
    let start: Date
    let particles: [ConfettiParticle]
    let lifetime: TimeInterval
    let reduceMotion: Bool

    var body: some View {
        TimelineView(.animation) { timeline in
            let time = timeline.date.timeIntervalSince(start)
            Canvas { context, size in
                if reduceMotion {
                    drawStill(in: &context, size: size, time: time)
                } else {
                    drawBurst(in: &context, size: size, time: time)
                }
            }
        }
    }

    private func fade(_ time: TimeInterval) -> Double {
        let fadeStart = lifetime * 0.65
        return time < fadeStart ? 1 : max(0, (lifetime - time) / (lifetime - fadeStart))
    }

    /// Confetti shoots up from the middle, then falls under gravity while spinning.
    private func drawBurst(in context: inout GraphicsContext, size: CGSize, time: TimeInterval) {
        let reach = max(size.width, size.height)
        let unit = min(size.width, size.height)
        let origin = CGPoint(x: size.width / 2, y: size.height * 0.55)
        let gravity = reach * 1.6
        let opacity = fade(time)
        for particle in particles {
            let speed = particle.speed * reach
            let x = origin.x + cos(particle.angle) * speed * time
            let y = origin.y + sin(particle.angle) * speed * time + 0.5 * gravity * time * time
            guard y < size.height + unit * 0.1 else { continue }
            var layer = context
            layer.opacity = opacity
            layer.translateBy(x: x, y: y)
            layer.rotate(by: .radians(particle.spin + particle.spinRate * time))
            draw(particle, in: &layer, side: particle.size * unit)
        }
    }

    /// With Reduce Motion on, a ring of stars simply fades in and out: nothing flies across the screen.
    private func drawStill(in context: inout GraphicsContext, size: CGSize, time: TimeInterval) {
        let unit = min(size.width, size.height)
        let center = CGPoint(x: size.width / 2, y: size.height * 0.5)
        let progress = min(time / lifetime, 1)
        let opacity = sin(progress * .pi)
        for (index, particle) in particles.prefix(10).enumerated() {
            let angle = Double(index) / 10 * 2 * .pi
            var layer = context
            layer.opacity = opacity
            layer.translateBy(x: center.x + cos(angle) * unit * 0.36, y: center.y + sin(angle) * unit * 0.36)
            draw(ConfettiParticle(angle: 0, speed: 0, spin: 0, spinRate: 0, size: particle.size, colorIndex: particle.colorIndex, shape: .star), in: &layer, side: particle.size * unit * 1.6)
        }
    }

    private func draw(_ particle: ConfettiParticle, in context: inout GraphicsContext, side: CGFloat) {
        let color = Theme.crayons[particle.colorIndex % Theme.crayons.count]
        switch particle.shape {
        case .star:
            context.fill(StarShape().path(in: CGRect(x: -side, y: -side, width: side * 2, height: side * 2)), with: .color(color))
        case .circle:
            context.fill(Path(ellipseIn: CGRect(x: -side / 2, y: -side / 2, width: side, height: side)), with: .color(color))
        case .ribbon:
            context.fill(Path(roundedRect: CGRect(x: -side * 0.8, y: -side * 0.3, width: side * 1.6, height: side * 0.6), cornerRadius: side * 0.15), with: .color(color))
        }
    }
}

/// A five-pointed star filling its rectangle.
private nonisolated struct StarShape: Shape {
    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let outer = min(rect.width, rect.height) / 2
        let inner = outer * 0.48
        var path = Path()
        for point in 0..<10 {
            let radius = point.isMultiple(of: 2) ? outer : inner
            let angle = Double(point) * .pi / 5 - .pi / 2
            let position = CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
            if point == 0 { path.move(to: position) } else { path.addLine(to: position) }
        }
        path.closeSubpath()
        return path
    }
}
