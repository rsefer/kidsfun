import Testing
@testable import KidsFun

struct ConfettiParticleTests {
    @Test func burstsLaunchUpwardsInVariedColorsAndShapes() {
        var generator = SeededGenerator(seed: 7)
        let particles = ConfettiParticle.burst(count: 60, colors: 8, using: &generator)
        #expect(particles.count == 60)
        #expect(particles.allSatisfy { $0.angle < 0 && $0.angle > -.pi })
        #expect(particles.allSatisfy { (0..<8).contains($0.colorIndex) })
        #expect(Set(particles.map(\.colorIndex)).count > 3)
        #expect(Set(particles.map(\.shape)).count == ConfettiParticle.Shape.allCases.count)
    }
}
