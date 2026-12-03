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
        ZStack(alignment: .topLeading) {
            GameBackground()
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            closeButton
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
            .padding(PlatformMetrics.screenPadding)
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
