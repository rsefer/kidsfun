import AVFoundation
import Observation

/// Speaks game prompts with the system's synthesized voice. Only one phrase plays at a time; starting another
/// cuts the first off. `say` returns once the phrase has finished (immediately when speaking is switched off).
@MainActor
@Observable
final class Speaker: NSObject, AVSpeechSynthesizerDelegate {
    @ObservationIgnored private let synthesizer = AVSpeechSynthesizer()
    @ObservationIgnored private var continuation: CheckedContinuation<Void, Never>?
    @ObservationIgnored private var currentUtterance: ObjectIdentifier?
    @ObservationIgnored private var audioSessionIsReady = false
    private let settings: AppSettings

    init(settings: AppSettings) {
        self.settings = settings
        super.init()
        synthesizer.delegate = self
    }

    /// What every find-the-… game says when the right thing is tapped.
    func sayCorrect() async {
        await say("Correct!")
    }

    func say(_ text: String) async {
        stop()
        guard settings.speaksAloud, !text.isEmpty else { return }
        prepareAudioSession()

        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
        // A little slower and brighter than normal, for small listeners.
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.85
        utterance.pitchMultiplier = 1.1
        currentUtterance = ObjectIdentifier(utterance)
        await withCheckedContinuation { continuation in
            self.continuation = continuation
            synthesizer.speak(utterance)
        }
    }

    func stop() {
        synthesizer.stopSpeaking(at: .immediate)
        currentUtterance = nil
        finishWaiting()
    }

    private func finishWaiting() {
        continuation?.resume()
        continuation = nil
    }

    private func prepareAudioSession() {
        guard !audioSessionIsReady else { return }
        audioSessionIsReady = true
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
        try? session.setActive(true)
    }

    // MARK: AVSpeechSynthesizerDelegate

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        Task { @MainActor in self.finish(ifCurrent: id) }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        Task { @MainActor in self.finish(ifCurrent: id) }
    }

    /// Ignores callbacks for phrases that were already replaced, so a stale "finished" can't release a newer wait.
    private func finish(ifCurrent id: ObjectIdentifier) {
        guard currentUtterance == id else { return }
        currentUtterance = nil
        finishWaiting()
    }
}

extension Subject {
    /// The name as it should be spoken ("T. rex" would otherwise be read with a stop).
    nonisolated var spokenName: String {
        name.replacing(".", with: "")
    }
}
