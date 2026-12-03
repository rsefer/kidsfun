import SwiftUI

/// The calm frame every game plays in: a soft pastel background and a Close button that (unless switched off in
/// Settings) asks a grown-up question first. On Apple TV the remote's Menu button goes through the same gate.
struct GameContainer<Content: View>: View {
    @ViewBuilder let content: Content

    @Environment(AppSettings.self) private var settings
    @Environment(Speaker.self) private var speaker
    @Environment(\.dismiss) private var dismiss
    @State private var showsGate = false

    var body: some View {
        ZStack {
            GameBackground()
            VStack(spacing: 0) {
                // Apple TV's focus engine only moves to views directly in the direction pressed, so the Close button
                // and the game each fill a focus section; otherwise Down from the corner never reaches the game.
                closeButton
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .tvFocusSection()
                content
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .tvFocusSection()
            }
        }
        .sheet(isPresented: $showsGate) {
            ParentGateView(
                onPass: {
                    showsGate = false
                    dismiss()
                },
                onCancel: { showsGate = false }
            )
        }
        #if os(tvOS)
        .onExitCommand(perform: requestClose)
        #endif
        .onDisappear { speaker.stop() }
    }

    private var closeButton: some View {
        Button("Close", systemImage: "xmark", action: requestClose)
            .labelStyle(.iconOnly)
            .buttonStyle(.glass)
            .padding([.top, .leading], PlatformMetrics.screenPadding)
            .accessibilityHint(settings.requiresParentGate ? "Asks a grown-up question first" : "Leaves the game")
    }

    private func requestClose() {
        if settings.requiresParentGate {
            showsGate = true
        } else {
            dismiss()
        }
    }
}

/// Muted pastel wash: easy on the eyes, nothing to chase.
struct GameBackground: View {
    var body: some View {
        LinearGradient(
            colors: [.indigo.opacity(0.12), .teal.opacity(0.12)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .background(.background)
        .ignoresSafeArea()
    }
}

private extension View {
    /// Groups a region for Apple TV's focus engine (see `GameContainer`); iOS has no focus sections.
    func tvFocusSection() -> some View {
        #if os(tvOS)
        focusSection()
        #else
        self
        #endif
    }
}
