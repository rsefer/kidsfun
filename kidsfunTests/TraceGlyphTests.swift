import CoreGraphics
import Testing
@testable import KidsFun

struct TraceGlyphTests {
    @Test func coversEveryLetterInBothCasesAndDigit() {
        let characters = TraceGlyph.all.map(\.character)
        #expect(characters.count == 62)
        #expect(Set(characters) == Set("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789"))
    }

    @Test func everyStrokeStaysInsideTheUnitSquare() {
        for glyph in TraceGlyph.all {
            #expect(!glyph.strokes.isEmpty)
            for stroke in glyph.strokes {
                #expect(stroke.points.count >= 2, "\(glyph.character) has a stroke with too few points")
                #expect(stroke.points.allSatisfy { (0...1).contains($0.x) && (0...1).contains($0.y) }, "\(glyph.character) leaves the square")
            }
        }
    }

    /// Walks a fingertip along each stroke's own points, as a child would, and checks every stroke can be finished.
    @Test func followingEachStrokeCompletesIt() {
        for glyph in TraceGlyph.all {
            for stroke in glyph.strokes {
                var progress = 0.0
                for (a, b) in zip(stroke.points, stroke.points.dropFirst()) {
                    let steps = max(Int(hypot(b.x - a.x, b.y - a.y) / 0.02), 1)
                    for step in 0...steps {
                        let t = Double(step) / Double(steps)
                        progress = stroke.advance(from: progress, touch: CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t))
                    }
                }
                #expect(stroke.isComplete(progress), "\(glyph.character) can't be traced")
            }
        }
    }

    @Test func touchesOffThePathOrFarAheadDoNothing() throws {
        let stroke = try #require(TraceGlyph.all.first { $0.character == "L" }?.strokes.first)
        #expect(stroke.advance(from: 0, touch: CGPoint(x: 0.5, y: 0.5)) == 0)
        #expect(stroke.advance(from: 0, touch: stroke.points.last!) == 0)
        #expect(stroke.advance(from: 0, touch: stroke.start) == 0)
        #expect(stroke.advance(from: 0, touch: CGPoint(x: stroke.start.x, y: stroke.start.y + 0.2)) > 0.15)
    }

    @Test func glyphsHaveSpokenNames() {
        #expect(TraceGlyph.all.allSatisfy { !$0.spokenName.isEmpty })
        #expect(TraceGlyph.all.first { $0.character == "5" }?.spokenName == "five")
        #expect(TraceGlyph.all.first { $0.character == "B" }?.spokenName == "bee")
        #expect(TraceGlyph.all.first { $0.character == "b" }?.spokenName == "bee")
    }
}
