import SwiftUI

/// Full-screen slideshow of 10–20 random Wikipedia photos of one subject, or a mix from a whole category.
/// iPhone/iPad: swipe, tap the controls. Apple TV: arrow keys or swipes on the remote, Play/Pause, Menu to exit.
struct SlideshowView: View {
    @State private var model: SlideshowModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(AppSettings.self) private var settings

    init(source: SlideshowSource) {
        _model = State(initialValue: SlideshowModel(source: source))
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            switch model.phase {
            case .loading:
                ProgressView("Finding \(model.source.title) photos…")
                    .controlSize(.large)
            case .ready:
                slides
            case .failed(let message):
                failure(message)
            }
        }
        .preferredColorScheme(.dark)
        .task { await model.load() }
        .task(id: AutoAdvance(index: model.index, isPlaying: model.isPlaying && model.phase == .ready)) {
            await advanceAfterDelay()
        }
        .onAppear { setIdleTimerDisabled(true) }
        .onDisappear { setIdleTimerDisabled(false) }
    }

    // MARK: Slides

    @ViewBuilder
    private var slides: some View {
        #if os(tvOS)
        if let photo = model.currentPhoto {
            SlideView(photo: photo)
                .id(photo.id)
                .transition(.opacity)
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.6), value: model.index)
                .ignoresSafeArea()
                .focusable()
                .focusEffectDisabled()
                .onMoveCommand { direction in
                    switch direction {
                    case .left: model.previous()
                    case .right: model.next()
                    default: break
                    }
                }
                .onPlayPauseCommand { model.isPlaying.toggle() }
                .overlay(alignment: .topTrailing) { PositionBadge(model: model).padding(PlatformMetrics.screenPadding) }
        }
        #else
        TabView(selection: $model.index) {
            ForEach(Array(model.photos.enumerated()), id: \.element.id) { offset, photo in
                SlideView(photo: photo).tag(offset)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .ignoresSafeArea()
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.4), value: model.index)
        .overlay(alignment: .top) { controls }
        #endif
    }

    #if !os(tvOS)
    private var controls: some View {
        HStack {
            Button("Close", systemImage: "xmark") { dismiss() }
                .buttonStyle(.glass)
            Spacer()
            PositionBadge(model: model)
            Button(
                model.isPlaying ? "Pause" : "Play",
                systemImage: model.isPlaying ? "pause.fill" : "play.fill"
            ) { model.isPlaying.toggle() }
            .buttonStyle(.glass)
        }
        .labelStyle(.iconOnly)
        .padding(.horizontal)
        .padding(.top, 8)
    }
    #endif

    private func failure(_ message: String) -> some View {
        ContentUnavailableView {
            Label("Can't Load \(model.source.title) Photos", systemImage: "wifi.slash")
        } description: {
            Text(message)
        } actions: {
            Button("Try Again") { Task { await model.load() } }
            Button("Close") { dismiss() }
        }
    }

    // MARK: Playback

    private struct AutoAdvance: Equatable {
        var index: Int
        var isPlaying: Bool
    }

    private func advanceAfterDelay() async {
        guard model.isPlaying, model.phase == .ready else { return }
        let interval = reduceMotion ? settings.slideInterval * 1.5 : settings.slideInterval
        try? await Task.sleep(for: interval)
        guard !Task.isCancelled else { return }
        model.next()
    }

    /// Keeps the screen awake while slides play.
    private func setIdleTimerDisabled(_ disabled: Bool) {
        #if canImport(UIKit)
        UIApplication.shared.isIdleTimerDisabled = disabled
        #endif
    }
}

/// "3 of 14" in a glass capsule.
private struct PositionBadge: View {
    let model: SlideshowModel

    var body: some View {
        Text("\(model.index + 1) of \(model.photos.count)")
            .font(.callout.monospacedDigit())
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .glassEffect(.regular, in: .capsule)
            .accessibilityLabel("Photo \(model.index + 1) of \(model.photos.count)")
    }
}
