import SwiftUI

/// "Grown-ups only": answer a sum to continue. A wrong answer just asks a new question.
struct ParentGateView: View {
    let onPass: () -> Void
    let onCancel: () -> Void

    @State private var challenge = ParentGateChallenge.random()
    @State private var wrongAnswers = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Wide enough for any answer, so one-digit and two-digit choices make equal buttons.
    #if os(tvOS)
    private let choiceMinWidth: CGFloat = 96
    #else
    private let choiceMinWidth: CGFloat = 56
    #endif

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
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text(challenge.question)
                    .font(.title2)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .accessibilityAddTraits(.isHeader)
            }
            // One row of four equal buttons; a 2×2 block when large text or a narrow screen won't fit them.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 16) { choiceButtons }
                Grid(horizontalSpacing: 16, verticalSpacing: 16) {
                    GridRow {
                        choiceButton(challenge.choices[0], fillsWidth: true)
                        choiceButton(challenge.choices[1], fillsWidth: true)
                    }
                    GridRow {
                        choiceButton(challenge.choices[2], fillsWidth: true)
                        choiceButton(challenge.choices[3], fillsWidth: true)
                    }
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

    private var choiceButtons: some View {
        ForEach(challenge.choices, id: \.self) { choice in
            choiceButton(choice)
        }
    }

    private func choiceButton(_ choice: Int, fillsWidth: Bool = false) -> some View {
        Button { answer(choice) } label: {
            Text("\(choice)")
                .font(.title2.bold())
                .lineLimit(1)
                .fixedSize()
                .frame(minWidth: choiceMinWidth, maxWidth: fillsWidth ? .infinity : nil)
        }
        .buttonStyle(.bordered)
        .controlSize(.large)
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
