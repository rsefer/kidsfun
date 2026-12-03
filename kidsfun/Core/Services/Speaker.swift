import AVFoundation
import Foundation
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
    @ObservationIgnored private var pebblePlayer: AVAudioPlayer?
    /// Bumped whenever speech is cut off, so a phrase waiting behind the pebble sound can tell it's been replaced.
    @ObservationIgnored private var interruptions = 0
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

    /// What every game does when a wrong answer is chosen: a brief, gently negative "pebble" sound, then (if given)
    /// a phrase saying what was tapped.
    func sayIncorrect(_ text: String? = nil) async {
        stop()
        let interruption = interruptions
        prepareAudioSession()
        pebblePlayer = try? AVAudioPlayer(data: PebbleSound.wavData)
        pebblePlayer?.volume = 0.6
        pebblePlayer?.play()
        guard let text else { return }
        try? await Task.sleep(for: PebbleSound.duration)
        guard interruption == interruptions else { return }
        await say(text)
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
        interruptions += 1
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

/// A short, soft "pebble dropped in water" sound: two quick falling notes with a plucked decay. Synthesized once, so
/// the app ships no audio files.
private enum PebbleSound {
    static let duration = Duration.milliseconds(320)

    static let wavData: Data = {
        let sampleRate = 44_100.0
        // A falling minor third reads as "not quite".
        let notes: [(frequency: Double, start: Double, length: Double)] = [(392, 0, 0.14), (311, 0.12, 0.2)]
        let total = notes.map { $0.start + $0.length }.max() ?? 0
        var samples = [Int16](repeating: 0, count: Int(total * sampleRate))
        for note in notes {
            let first = Int(note.start * sampleRate)
            for index in 0..<Int(note.length * sampleRate) where first + index < samples.count {
                let time = Double(index) / sampleRate
                let attack = min(time / 0.004, 1)
                let envelope = attack * exp(-time * 14)
                let tone = sin(2 * .pi * note.frequency * time) + 0.3 * sin(4 * .pi * note.frequency * time)
                let value = Double(samples[first + index]) + tone * envelope * 0.45 * Double(Int16.max)
                samples[first + index] = Int16(max(min(value, Double(Int16.max)), Double(Int16.min)))
            }
        }
        return wav(samples, sampleRate: Int(sampleRate))
    }()

    /// Wraps 16-bit mono samples in a minimal WAV header.
    private static func wav(_ samples: [Int16], sampleRate: Int) -> Data {
        func bytes<T: FixedWidthInteger>(_ value: T) -> [UInt8] {
            withUnsafeBytes(of: value.littleEndian) { Array($0) }
        }
        let dataSize = samples.count * 2
        var data = Data("RIFF".utf8)
        data += bytes(UInt32(36 + dataSize))
        data += Data("WAVEfmt ".utf8)
        data += bytes(UInt32(16)) + bytes(UInt16(1)) + bytes(UInt16(1))
        data += bytes(UInt32(sampleRate)) + bytes(UInt32(sampleRate * 2)) + bytes(UInt16(2)) + bytes(UInt16(16))
        data += Data("data".utf8)
        data += bytes(UInt32(dataSize))
        for sample in samples { data += bytes(sample) }
        return data
    }
}
