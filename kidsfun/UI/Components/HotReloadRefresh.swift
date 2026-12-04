import SwiftUI

#if DEBUG
/// During `make hotreload` the injected shim posts this after each reload. SwiftUI only re-runs `body` for views whose
/// inputs changed, so a reloaded body wouldn't show without this: it gives the screen a new identity to rebuild from.
/// Nothing posts the notification in a normal run, so this does nothing then.
private struct RefreshOnHotReload: ViewModifier {
    @State private var generation = 0

    func body(content: Content) -> some View {
        content
            .id(generation)
            .onReceive(NotificationCenter.default.publisher(for: Notification.Name("HotReloadDidFinish"))) { _ in
                generation += 1
            }
    }
}

extension View {
    /// Rebuilds this screen after a hot reload (debug builds only). Local `@State` inside it starts over.
    func refreshesOnHotReload() -> some View {
        modifier(RefreshOnHotReload())
    }
}
#else
extension View {
    func refreshesOnHotReload() -> some View {
        self
    }
}
#endif
