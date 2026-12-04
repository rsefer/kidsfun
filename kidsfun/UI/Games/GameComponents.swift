import Kingfisher
import SwiftUI

/// Waits for the lead photos (shared with the Photos tab) and hands the pictured subjects to a game.
struct SubjectGameHost<Content: View>: View {
    @ViewBuilder let content: ([Subject]) -> Content
    @Environment(PhotoCatalog.self) private var catalog

    var body: some View {
        let subjects = catalog.gameSubjects
        if !subjects.isEmpty {
            content(subjects)
        } else if catalog.isLoading || catalog.failureMessage == nil {
            ProgressView().controlSize(.large)
                .task { await catalog.loadIfNeeded() }
        } else {
            ContentUnavailableView {
                Label("Can't Load Pictures", systemImage: "wifi.slash")
            } description: {
                Text(catalog.failureMessage ?? "")
            } actions: {
                Button("Try Again") { Task { await catalog.load() } }
            }
        }
    }
}

/// A subject's lead photo filling whatever space it's given (cropped to fit, no rounding).
struct GameImage: View {
    let subject: Subject
    @Environment(PhotoCatalog.self) private var catalog

    var body: some View {
        if let url = catalog.gameImage(for: subject) {
            KFImage(url)
                .placeholder { PhotoPlaceholder() }
                .fade(duration: 0.25)
                .resizable()
                .scaledToFill()
        } else {
            PhotoPlaceholder()
        }
    }
}

/// A subject's lead photo, large and rounded.
struct GamePhoto: View {
    let subject: Subject

    var body: some View {
        Color.clear
            .aspectRatio(4 / 3, contentMode: .fit)
            .overlay { GameImage(subject: subject) }
            .background(.white)
            .clipShape(.rect(cornerRadius: PlatformMetrics.cardCornerRadius * 1.5))
    }
}

/// The one big "next" button games share: a single, forgiving target.
struct GameNextButton: View {
    var systemImage = "arrow.right"
    var label: LocalizedStringKey = "Next"
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 34, weight: .bold))
                .frame(width: 88, height: 88)
        }
        .buttonStyle(.glassProminent)
        .buttonBorderShape(.circle)
        .tint(Theme.go)
        .accessibilityLabel(label)
    }
}

/// Hands Apple TV's focus to `value` once the view has updated: a view that is hidden or disabled can't take it yet,
/// and focus is otherwise lost when the focused view disappears. Pass a longer `delay` when views leave with an animation.
@MainActor
func moveFocus<Value: Hashable>(_ focus: FocusState<Value?>.Binding, to value: Value?, delay: Duration = .milliseconds(150)) {
    Task {
        try? await Task.sleep(for: delay)
        focus.wrappedValue = value
    }
}

extension Font {
    /// The big friendly word a game shows under its picture.
    static var gameWord: Font {
        #if os(tvOS)
        .system(size: 80, weight: .bold, design: .rounded)
        #else
        .system(size: 52, weight: .bold, design: .rounded)
        #endif
    }
}

extension View {
    /// A short, gentle side-to-side wiggle each time `trigger` changes — the only feedback a wrong tap gets.
    func wiggle(trigger: Int) -> some View {
        modifier(WiggleModifier(trigger: trigger))
    }
}

private struct WiggleModifier: ViewModifier {
    let trigger: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        if reduceMotion {
            content
        } else {
            content.keyframeAnimator(initialValue: 0.0, trigger: trigger) { view, offset in
                view.offset(x: offset)
            } keyframes: { _ in
                KeyframeTrack {
                    CubicKeyframe(-10, duration: 0.08)
                    CubicKeyframe(10, duration: 0.12)
                    CubicKeyframe(-6, duration: 0.1)
                    CubicKeyframe(0, duration: 0.08)
                }
            }
        }
    }
}
