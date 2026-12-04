import SwiftUI

/// How the editor divides its space: the picture gets as much as it can, in whichever arrangement makes it biggest, and
/// the sticker tray takes what's left (beside the picture, or below it).
nonisolated struct ArtworkEditorLayout: Equatable {
    let isBeside: Bool
    let canvas: CGSize
    /// The tray's width when beside the picture, its height when below.
    let trayLength: CGFloat

    static func best(in size: CGSize, spacing: CGFloat, minTrayWidth: CGFloat, minTrayHeight: CGFloat) -> ArtworkEditorLayout {
        let beside = fit(CGSize(width: size.width - minTrayWidth - spacing, height: size.height))
        let below = fit(CGSize(width: size.width, height: size.height - minTrayHeight - spacing))
        if beside.width > below.width {
            return ArtworkEditorLayout(isBeside: true, canvas: beside, trayLength: size.width - beside.width - spacing)
        }
        return ArtworkEditorLayout(isBeside: false, canvas: below, trayLength: size.height - below.height - spacing)
    }

    /// The largest picture-shaped rectangle inside `available`.
    private static func fit(_ available: CGSize) -> CGSize {
        let width = max(0, min(available.width, available.height * ArtworkLayout.aspectRatio))
        return CGSize(width: width, height: width / ArtworkLayout.aspectRatio)
    }
}

/// Where a picture is made: stick stickers on from the tray, then move, resize and turn them. On a touch screen you drag,
/// pinch and twist; VoiceOver gets actions, and Apple TV's remote gets arrow buttons since it can't touch a sticker.
struct ArtworkEditorView: View {
    let artworkID: Artwork.ID

    @Environment(ArtworkStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var selection: StickerPlacement.ID?
    @State private var categoryID = StickerCatalog.categories[0].id
    @State private var choosingBackground = false
    @State private var confirmsClear = false

    #if os(tvOS)
    private let stickerFont: CGFloat = 60
    private let stickerCell: CGFloat = 96
    private let minTrayWidth: CGFloat = 440
    private let minTrayHeight: CGFloat = 260
    private let spacing: CGFloat = 32
    #else
    private let stickerFont: CGFloat = 38
    private let stickerCell: CGFloat = 60
    private let minTrayWidth: CGFloat = 250
    private let minTrayHeight: CGFloat = 130
    private let spacing: CGFloat = 16
    #endif

    private var artwork: Artwork? { store.artwork(withID: artworkID) }

    var body: some View {
        ZStack {
            AppBackground()
            if let artwork {
                VStack(spacing: spacing) {
                    header(artwork)
                    GeometryReader { proxy in
                        let layout = ArtworkEditorLayout.best(in: proxy.size, spacing: spacing, minTrayWidth: minTrayWidth, minTrayHeight: minTrayHeight)
                        if layout.isBeside {
                            HStack(alignment: .top, spacing: spacing) {
                                canvas(artwork, size: layout.canvas)
                                tray.frame(width: layout.trayLength)
                            }
                        } else {
                            VStack(spacing: spacing) {
                                canvas(artwork, size: layout.canvas)
                                tray.frame(height: layout.trayLength)
                            }
                            .frame(maxWidth: .infinity)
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

    /// One roomy row: Done on the left, the rest on the right. Apple TV also gets the arrows that move a sticker.
    private func header(_ artwork: Artwork) -> some View {
        let selectedID = selection.flatMap { selected in artwork.placements.contains { $0.id == selected } ? selected : nil }
        return HStack(spacing: 16) {
            Button("Done", systemImage: "checkmark") { dismiss() }
                .buttonStyle(.glassProminent)
                .tint(Theme.go)
                .fixedSize()
            #if os(tvOS)
            moveControls(artwork, selectedID: selectedID)
            #endif
            Spacer(minLength: 16)
            Button("Background", systemImage: "photo") { choosingBackground = true }
                .buttonStyle(.glass)
                .fixedSize()
            Button("Remove Sticker", systemImage: "trash", role: .destructive) {
                if let selectedID {
                    store.edit(artworkID) { $0.remove(selectedID) }
                    selection = nil
                }
            }
            .labelStyle(.iconOnly)
            .buttonStyle(.glass)
            .disabled(selectedID == nil)
            .contextMenu {
                Button("Start Over", systemImage: "trash", role: .destructive) { confirmsClear = true }
                    .disabled(artwork.placements.isEmpty)
            }
        }
        .labelStyle(.titleAndIcon)
        .lineLimit(1)
        #if os(tvOS)
        .controlSize(.large)
        #endif
        .padding(.horizontal, 4)
    }

    private func canvas(_ artwork: Artwork, size: CGSize) -> some View {
        EditableCanvas(
            artwork: artwork,
            selection: $selection,
            onChange: { id, change in store.edit(artworkID) { change(&$0, id) } }
        )
        .frame(width: size.width, height: size.height)
        .clipShape(.rect(cornerRadius: PlatformMetrics.cardCornerRadius, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: PlatformMetrics.cardCornerRadius, style: .continuous).strokeBorder(Theme.border, lineWidth: 1) }
        .shadow(color: .black.opacity(0.12), radius: 10, y: 5)
    }

    #if os(tvOS)
    // MARK: Apple TV: moving a sticker

    private func moveControls(_ artwork: Artwork, selectedID: StickerPlacement.ID?) -> some View {
        HStack(spacing: 12) {
            move("Left", "arrow.left", selectedID, dx: -0.04, dy: 0)
            move("Up", "arrow.up", selectedID, dx: 0, dy: -0.04)
            move("Down", "arrow.down", selectedID, dx: 0, dy: 0.04)
            move("Right", "arrow.right", selectedID, dx: 0.04, dy: 0)
            Button("Next Sticker", systemImage: "arrow.triangle.2.circlepath") { selectNext(in: artwork) }
                .disabled(artwork.placements.isEmpty)
        }
        .labelStyle(.iconOnly)
        .buttonStyle(.bordered)
    }

    private func move(_ title: LocalizedStringKey, _ systemImage: String, _ id: StickerPlacement.ID?, dx: Double, dy: Double) -> some View {
        Button(title, systemImage: systemImage) {
            if let id { store.edit(artworkID) { $0.nudge(id, dx: dx, dy: dy) } }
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
    #endif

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
