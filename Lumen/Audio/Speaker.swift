import AVFoundation

final class Speaker {
    private let synthesizer = AVSpeechSynthesizer()

    init() {
        // Speak over other audio (ducking it) and keep working with the silent switch on.
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: [.duckOthers, .mixWithOthers])
    }

    func say(_ text: String, interrupt: Bool = true) {
        if interrupt && synthesizer.isSpeaking { synthesizer.stopSpeaking(at: .word) }
        let utterance = AVSpeechUtterance(string: text)
        // Use the voice and rate the person already chose for VoiceOver / Spoken Content.
        utterance.prefersAssistiveTechnologySettings = true
        synthesizer.speak(utterance)
    }

    func stop() {
        synthesizer.stopSpeaking(at: .immediate)
    }
}
