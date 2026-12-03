import SwiftUI

/// "Grown-ups only": answer a sum to continue. A wrong answer just asks a new question.
struct ParentGateView: View {
    let onPass: () -> Void
    let onCancel: () -> Void

    @State private var challenge = ParentGateChallenge.random()
    @State private var wrongAnswers = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 28) {
            Image(systemName: "lock.fill")
                .font(.largeTitle)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            VStack(spacing: 8) {
                Text("Grown-ups only")
                    .font(.title.bold())
                    .fontDesign(.rounded)
                Text(challenge.question)
                    .font(.title2)
                    .accessibilityAddTraits(.isHeader)
            }
            HStack(spacing: 16) {
                ForEach(challenge.choices, id: \.self) { choice in
                    Button("\(choice)") { answer(choice) }
                        .font(.title2.bold())
                        .buttonStyle(.bordered)
                        .controlSize(.large)
                }
            }
            .keyframeAnimator(initialValue: 0.0, trigger: wrongAnswers) { content, offset in
                content.offset(x: reduceMotion ? 0 : offset)
            } keyframes: { _ in
                KeyframeTrack {
                    LinearKeyframe(-10, duration: 0.06)
                    LinearKeyframe(10, duration: 0.1)
                    LinearKeyframe(0, duration: 0.06)
                }
            }
            Button("Cancel", role: .cancel, action: onCancel)
        }
        .padding(40)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .interactiveDismissDisabled()
    }

    private func answer(_ choice: Int) {
        if challenge.isCorrect(choice) {
            onPass()
        } else {
            wrongAnswers += 1
            challenge = .random()
        }
    }
}

#Preview {
    ParentGateView(onPass: {}, onCancel: {})
}
