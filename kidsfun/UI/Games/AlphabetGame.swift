import SwiftUI

/// A to Z, one letter at a time, each with a picture (from any category) that starts with it. Tap the picture to
/// hear "A. A is for Airplane."; the arrow moves to the next letter and loops back to A after the last.
struct AlphabetGame: View {
    private let index: AlphabetIndex
    @Environment(Speaker.self) private var speaker
    @State private var letterPosition = 0
    @State private var subject: Subject?

    init(subjects: [Subject]) {
        index = AlphabetIndex(subjects: subjects)
    }

    private var letter: Character? {
        index.letters.isEmpty ? nil : index.letters[letterPosition % index.letters.count]
    }

    var body: some View {
        VStack(spacing: 20) {
            Spacer(minLength: 64)
            if let letter, let subject {
                Text("\(String(letter))\(String(letter).lowercased())")
                    .font(.system(size: 150, weight: .heavy, design: .rounded))
                    .foregroundStyle(.indigo)
                    .accessibilityLabel(Text(String(letter)))

                Button {
                    Task { await speak(letter, subject) }
                } label: {
                    GamePhoto(subject: subject)
                }
                .cardButtonStyle()
                .frame(maxWidth: 640)
                .accessibilityLabel(Text(subject.name))
                .accessibilityHint("Says the letter and the word")

                Text("\(String(letter)) is for \(subject.name)")
                    .font(.gameWord)
                    .minimumScaleFactor(0.4)
                    .lineLimit(1)
            }
            Spacer()
            GameNextButton(action: advance)
        }
        .padding(PlatformMetrics.screenPadding)
        .task {
            if subject == nil { pickSubject() }
        }
        .task(id: letterPosition) {
            if let letter, let subject { await speak(letter, subject) }
        }
    }

    private func speak(_ letter: Character, _ subject: Subject) async {
        await speaker.say("\(AlphabetIndex.spokenName(of: letter)). \(AlphabetIndex.spokenName(of: letter)) is for \(subject.spokenName).")
    }

    private func advance() {
        letterPosition += 1
        pickSubject()
    }

    private func pickSubject() {
        guard let letter else { return }
        subject = index.subjects(for: letter).randomElement()
    }
}
