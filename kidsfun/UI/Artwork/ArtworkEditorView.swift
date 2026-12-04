import SwiftUI

/// Where a picture is made: stick stickers on from the tray, then move, resize and turn them. On a touch screen you drag,
/// pinch and twist; every screen (and Apple TV's remote) also gets buttons, and VoiceOver gets actions.
struct ArtworkEditorView: View {
    let artworkID: Artwork.ID

    @Environment(ArtworkStore.self) private var store
    @Environment(Speaker.self) private var speaker
    @Environment(\.dismiss) private var dismiss
    @State private var selection: StickerPlacement.ID?
    @State private var categoryID = StickerCatalog.categories[0].id
    @State private var choosingBackground = false
    @State private var confirmsClear = false

    #if os(tvOS)
    private let stickerFont: CGFloat = 60
    private let stickerCell: CGFloat = 96
    #else
    private let stickerFont: CGFloat = 38
    private let stickerCell: CGFloat = 60
    #endif

    private var artwork: Artwork? { store.artwork(withID: artworkID) }

    var body: some View {
        ZStack {
            AppBackground()
            if let artwork {
                GeometryReader { proxy in
                    if proxy.size.width > proxy.size.height * 1.15 {
                        HStack(alignment: .top, spacing: 20) {
                            VStack(spacing: 14) {
                                header
                                canvas(artwork)
                                tools(artwork)
                                Spacer(minLength: 0)
                            }
                            .frame(maxWidth: proxy.size.width * 0.62)
                            tray
                        }
                    } else {
                        VStack(spacing: 12) {
                            header
                            canvas(artwork)
                            tools(artwork)
                            tray
                        }
                    }
                }
                .padding(PlatformMetrics.screenPadding)
            }
        }
        .onAppear { if artwork == nil { dismiss() } }
        .sheet(isPresented: $choosingBackground) {
            BackgroundPickerView(title: "Change Background", selected: artwork?.background) { background in
                store.edit(artworkID) { $0.background = background }
                choosingBackground = false
            }
        }
        .confirmationDialog("Remove every sticker?", isPresented: $confirmsClear, titleVisibility: .visible) {
            Button("Start Over", role: .destructive) {
                store.edit(artworkID) { $0.removeAll() }
                selection = nil
            }
        }
    }

    // MARK: Header and canvas

    private var header: some View {
        HStack(spacing: 12) {
            Button("Done", systemImage: "checkmark") { dismiss() }
                .buttonStyle(.glassProminent)
                .tint(Theme.go)
            Spacer()
            Button("Background", systemImage: "photo") { choosingBackground = true }
                .buttonStyle(.glass)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
            Button("Start Over", systemImage: "trash") { confirmsClear = true }
                .labelStyle(.iconOnly)
                .buttonStyle(.glass)
                .disabled(artwork?.placements.isEmpty ?? true)
        }
        .labelStyle(.titleAndIcon)
        .controlSize(.large)
    }

    private func canvas(_ artwork: Artwork) -> some View {
        EditableCanvas(
            artwork: artwork,
            selection: $selection,
            onChange: { id, change in store.edit(artworkID) { change(&$0, id) } }
        )
        .clipShape(.rect(cornerRadius: PlatformMetrics.cardCornerRadius, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: PlatformMetrics.cardCornerRadius, style: .continuous).strokeBorder(Theme.border, lineWidth: 1) }
        .shadow(color: .black.opacity(0.12), radius: 10, y: 5)
    }

    // MARK: Tools for the selected sticker

    private func tools(_ artwork: Artwork) -> some View {
        let id = selection.flatMap { selected in artwork.placements.contains { $0.id == selected } ? selected : nil }
        return ScrollView(.horizontal) {
            HStack(spacing: 10) {
                #if os(tvOS)
                tool("Left", "arrow.left", id) { $0.nudge($1, dx: -0.04, dy: 0) }
                tool("Up", "arrow.up", id) { $0.nudge($1, dx: 0, dy: -0.04) }
                tool("Down", "arrow.down", id) { $0.nudge($1, dx: 0, dy: 0.04) }
                tool("Right", "arrow.right", id) { $0.nudge($1, dx: 0.04, dy: 0) }
                #endif
                tool("Smaller", "minus.magnifyingglass", id) { $0.scale($1, by: 1 / 1.25) }
                tool("Bigger", "plus.magnifyingglass", id) { $0.scale($1, by: 1.25) }
                tool("Turn Left", "rotate.left", id) { $0.rotate($1, by: -20) }
                tool("Turn Right", "rotate.right", id) { $0.rotate($1, by: 20) }
                tool("Bring to Front", "square.2.layers.3d.top.filled", id) { $0.bringToFront($1) }
                #if os(tvOS)
                Button("Next Sticker", systemImage: "arrow.triangle.2.circlepath") { selectNext(in: artwork) }
                    .disabled(artwork.placements.isEmpty)
                #endif
                Button("Remove", systemImage: "trash", role: .destructive) {
                    if let id {
                        store.edit(artworkID) { $0.remove(id) }
                        selection = nil
                    }
                }
                .disabled(id == nil)
            }
            .labelStyle(.iconOnly)
            .buttonStyle(.bordered)
            #if os(tvOS)
            .controlSize(.large)
            #endif
            .padding(.vertical, 6)
        }
        .scrollIndicators(.hidden)
    }

    private func tool(_ title: LocalizedStringKey, _ systemImage: String, _ id: StickerPlacement.ID?, _ change: @escaping (inout Artwork, StickerPlacement.ID) -> Void) -> some View {
        Button(title, systemImage: systemImage) {
            if let id { store.edit(artworkID) { change(&$0, id) } }
        }
        .disabled(id == nil)
    }

    /// Apple TV can't tap a sticker, so this walks the selection through them.
    private func selectNext(in artwork: Artwork) {
        let ids = artwork.placements.map(\.id)
        guard !ids.isEmpty else { return }
        let current = selection.flatMap { ids.firstIndex(of: $0) } ?? -1
        selection = ids[(current + 1) % ids.count]
    }

    // MARK: Tray

    private var tray: some View {
        let category = StickerCatalog.categories.first { $0.id == categoryID } ?? StickerCatalog.categories[0]
        return VStack(spacing: 10) {
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(StickerCatalog.categories) { category in
                        let isSelected = category.id == categoryID
                        Button { categoryID = category.id } label: {
                            Label(category.title, systemImage: category.systemImage)
                                .font(.subheadline.weight(.semibold))
                                .fontDesign(.rounded)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .foregroundStyle(isSelected ? .white : .primary)
                                .background(isSelected ? Theme.crayon(for: category.title) : Theme.surface, in: .capsule)
                                .overlay { Capsule().strokeBorder(Theme.border, lineWidth: 1) }
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(isSelected ? .isSelected : [])
                    }
                }
                .padding(.vertical, 4)
            }
            .scrollIndicators(.hidden)

            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: stickerCell), spacing: 10)], spacing: 10) {
                    ForEach(category.stickers) { sticker in
                        Button { add(sticker) } label: {
                            Text(sticker.emoji)
                                .font(.system(size: stickerFont))
                                .frame(maxWidth: .infinity, minHeight: stickerCell)
                                .background(Theme.surface, in: .rect(cornerRadius: 16, style: .continuous))
                                .overlay { RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Theme.border, lineWidth: 1) }
                        }
                        .cardButtonStyle()
                        .accessibilityLabel("\(sticker.name) sticker")
                        .accessibilityHint("Sticks it on your artwork")
                    }
                }
                .padding(4)
            }
        }
        .frame(maxHeight: .infinity)
    }

    private func add(_ sticker: Sticker) {
        var newID: StickerPlacement.ID?
        store.edit(artworkID) { newID = $0.add(sticker) }
        if let newID { selection = newID }
        Task { await speaker.say(sticker.name) }
    }
}

/// The picture being edited. On a touch screen each sticker follows a drag, a pinch and a twist; tapping the background
/// lets go of the sticker. Every sticker also exposes VoiceOver actions, which is how it moves without touch.
private struct EditableCanvas: View {
    let artwork: Artwork
    @Binding var selection: StickerPlacement.ID?
    let onChange: (StickerPlacement.ID, (inout Artwork, StickerPlacement.ID) -> Void) -> Void

    var body: some View {
        ZStack {
            ArtworkBackgroundView(background: artwork.background)
                .contentShape(.rect)
                .onTapGesture { selection = nil }
            GeometryReader { proxy in
                ForEach(artwork.placements) { placement in
                    EditableSticker(
                        placement: placement,
                        canvas: proxy.size,
                        isSelected: placement.id == selection,
                        select: { selection = placement.id },
                        change: { change in onChange(placement.id, change) }
                    )
                }
            }
        }
        .aspectRatio(ArtworkLayout.aspectRatio, contentMode: .fit)
        .clipped()
    }
}

private struct EditableSticker: View {
    let placement: StickerPlacement
    let canvas: CGSize
    let isSelected: Bool
    let select: () -> Void
    let change: ((inout Artwork, StickerPlacement.ID) -> Void) -> Void

    @State private var drag = CGSize.zero
    @State private var pinch = 1.0
    @State private var twist = Angle.zero

    private var name: String { StickerCatalog.sticker(withID: placement.stickerID)?.name ?? "Sticker" }

    var body: some View {
        let glyph = StickerGlyph(
            placement: StickerPlacement(
                id: placement.id, stickerID: placement.stickerID, x: placement.x, y: placement.y,
                scale: placement.scale * pinch, rotation: placement.rotation + twist.degrees
            ),
            canvasWidth: canvas.width
        )
        glyph
            .padding(6)
            .frame(minWidth: 44, minHeight: 44)
            .overlay {
                if isSelected {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(Theme.accent, style: StrokeStyle(lineWidth: 2.5, dash: [6, 4]))
                }
            }
            .contentShape(.rect)
            #if !os(tvOS)
            .onTapGesture(perform: select)
            .gesture(
                DragGesture(minimumDistance: 3)
                    .onChanged { value in
                        if !isSelected { select() }
                        drag = value.translation
                    }
                    .onEnded { value in
                        let x = placement.x + value.translation.width / canvas.width
                        let y = placement.y + value.translation.height / canvas.height
                        change { $0.move($1, toX: x, y: y) }
                        drag = .zero
                    }
            )
            .simultaneousGesture(
                MagnifyGesture()
                    .onChanged { pinch = $0.magnification }
                    .onEnded { value in
                        change { $0.scale($1, by: value.magnification) }
                        pinch = 1
                    }
            )
            .simultaneousGesture(
                RotateGesture()
                    .onChanged { twist = $0.rotation }
                    .onEnded { value in
                        change { $0.rotate($1, by: value.rotation.degrees) }
                        twist = .zero
                    }
            )
            #endif
            .position(x: placement.x * canvas.width + drag.width, y: placement.y * canvas.height + drag.height)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(name) sticker")
            .accessibilityAddTraits(isSelected ? [.isSelected, .isButton] : .isButton)
            .accessibilityAction(named: "Select", select)
            .accessibilityAction(named: "Move left") { change { $0.nudge($1, dx: -0.05, dy: 0) } }
            .accessibilityAction(named: "Move right") { change { $0.nudge($1, dx: 0.05, dy: 0) } }
            .accessibilityAction(named: "Move up") { change { $0.nudge($1, dx: 0, dy: -0.05) } }
            .accessibilityAction(named: "Move down") { change { $0.nudge($1, dx: 0, dy: 0.05) } }
            .accessibilityAction(named: "Bigger") { change { $0.scale($1, by: 1.25) } }
            .accessibilityAction(named: "Smaller") { change { $0.scale($1, by: 0.8) } }
            .accessibilityAction(named: "Remove") { change { $0.remove($1) } }
    }
}
