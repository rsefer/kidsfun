import SwiftUI

/// "Touch your nose": a friendly cartoon child to tap. A wrong tap wiggles that part and names it; the right one gets a
/// soft green outline and the arrow. There's no score and no failing.
struct BodyPartsGame: View {
    @Environment(Speaker.self) private var speaker
    @Environment(Celebration.self) private var celebration
    @State private var deck = GameDeck(BodyPart.allCases)
    @State private var target: BodyPart?
    @State private var found = false
    @State private var wiggles: [BodyRegion.ID: Int] = [:]
    @FocusState private var focus: Focus?

    /// Where Apple TV's focus should sit: on the figure while looking, on the arrow once found.
    private enum Focus: Hashable {
        case region(BodyRegion.ID)
        case next
    }

    /// Smallest comfortable tap target, in points.
    private let minimumTarget: CGFloat = 64

    var body: some View {
        VStack(spacing: 16) {
            if let target {
                Button {
                    Task { await speaker.say(target.prompt) }
                } label: {
                    Label(target.prompt, systemImage: "speaker.wave.2.fill")
                        .font(.gameWord)
                        .minimumScaleFactor(0.4)
                        .lineLimit(1)
                }
                .buttonStyle(.plain)
                .accessibilityHint("Says it again")

                figure(target: target)
            }
            GameNextButton(action: advance)
                .focused($focus, equals: .next)
                .opacity(found ? 1 : 0)
                .disabled(!found)
        }
        .padding(PlatformMetrics.screenPadding)
        .task {
            if target == nil { advance() }
        }
        .task(id: target) {
            if let target { await speaker.say(target.prompt) }
        }
    }

    private func figure(target: BodyPart) -> some View {
        Color.clear
            .aspectRatio(BodyFigure.size.width / BodyFigure.size.height, contentMode: .fit)
            .overlay {
                GeometryReader { proxy in
                    let scale = proxy.size.width / BodyFigure.size.width
                    ZStack {
                        ForEach(BodyFigure.regions) { region in
                            regionButton(region, scale: scale, target: target)
                        }
                    }
                    .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
                    .contentShape(.rect)
                    #if !os(tvOS)
                    // Touch goes through one gesture so the parts can share the figure's space sensibly; the
                    // buttons stay for VoiceOver.
                    .onTapGesture { point in
                        if let region = BodyFigure.region(at: point, scale: scale, minimumTarget: minimumTarget) {
                            choose(region, target: target)
                        }
                    }
                    #endif
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func regionButton(_ region: BodyRegion, scale: CGFloat, target: BodyPart) -> some View {
        let width = region.size.width * scale
        let height = region.size.height * scale
        let isAnswer = found && region.part == target
        return Button { choose(region, target: target) } label: {
            BodyRegionOutline(shape: region.shape)
                .fill(region.part.color)
                .overlay {
                    if region.part == .eyes {
                        Circle().fill(Color(red: 0.2, green: 0.17, blue: 0.2)).frame(width: width * 0.5, height: width * 0.5)
                    }
                }
                .overlay {
                    if isAnswer {
                        BodyRegionOutline(shape: region.shape).stroke(.green.opacity(0.7), lineWidth: 5)
                    }
                }
                .frame(width: width, height: height)
                .contentShape(.interaction, BodyRegionOutline(shape: region.shape))
        }
        .buttonStyle(.plain)
        #if !os(tvOS)
        .allowsHitTesting(false)
        #endif
        .focused($focus, equals: .region(region.id))
        .wiggle(trigger: wiggles[region.id, default: 0])
        .accessibilityLabel(Text(region.part.name.capitalized))
        .position(x: region.center.x * scale, y: region.center.y * scale)
    }

    private func choose(_ region: BodyRegion, target: BodyPart) {
        if target.accepts(region.part) {
            found = true
            moveFocus($focus, to: .next)
            Task { await speaker.sayCorrect() }
            celebration.fire()
        } else {
            wiggles[region.id, default: 0] += 1
            Task { await speaker.sayIncorrect(region.part.tapped) }
        }
    }

    private func advance() {
        guard let part = deck.next() else { return }
        found = false
        target = part
        moveFocus($focus, to: .region(BodyFigure.regions.first { $0.part == .tummy }?.id ?? 0))
    }
}
