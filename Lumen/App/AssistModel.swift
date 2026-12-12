import SwiftUI
import UIKit

@MainActor
final class AssistModel: ObservableObject {
    enum CameraState { case starting, running, unavailable, denied }

    @Published private(set) var mode: AssistMode = .text
    @Published private(set) var output = "Starting camera…"
    @Published private(set) var cameraState: CameraState = .starting
    @Published private(set) var isPaused = false
    @Published private(set) var torchOn = false
    @Published private(set) var lightLevel: Double = 0

    let camera = CameraController()
    private let speaker = Speaker()
    private let tone = TonePlayer()
    private let haptics = UINotificationFeedbackGenerator()

    private var stabilizer = TextStabilizer()
    private var voter = CurrencyVoter()
    private var lastScene: String?
    private var lastSceneSpokenAt = Date.distantPast

    init() {
        camera.analyzer.onResult = { [weak self] result in
            Task { @MainActor in self?.handle(result) }
        }
    }

    func start() async {
        guard await CameraController.requestAccess() else {
            cameraState = .denied
            show("Lumen needs the camera. Turn it on in Settings, then come back.", speak: true)
            return
        }
        camera.start { [weak self] ok in
            guard let self else { return }
            self.cameraState = ok ? .running : .unavailable
            if ok {
                self.select(self.mode, announce: true)
            } else {
                self.show("No camera is available on this device.", speak: true)
            }
        }
    }

    func select(_ newMode: AssistMode, announce: Bool = true) {
        mode = newMode
        camera.analyzer.mode = newMode
        stabilizer.reset()
        voter = CurrencyVoter()
        lastScene = nil
        if newMode == .light && !isPaused { tone.start() } else { tone.stop() }
        if announce { show(newMode.spokenHint, speak: true) }
    }

    func togglePause() {
        isPaused.toggle()
        if isPaused {
            speaker.stop()
            tone.stop()
            show("Paused", speak: true)
        } else {
            select(mode, announce: false)
            show("Resumed", speak: true)
        }
    }

    func repeatLast() {
        speaker.say(output)
    }

    func readEverything() {
        camera.analyzer.requestFullRead()
        speaker.say("Reading")
    }

    func toggleTorch() {
        torchOn.toggle()
        camera.setTorch(torchOn)
    }

    private func handle(_ result: AnalysisResult) {
        guard !isPaused else { return }
        switch result {
        case .fullText(let lines):
            let text = lines.joined(separator: "\n")
            show(text.isEmpty ? "No text found. Try moving the camera back a little." : text, speak: true)

        case .text(let lines):
            guard mode == .text, let text = stabilizer.ingest(lines) else { return }
            show(text, speak: true)

        case .money(let lines):
            guard mode == .money, let bill = voter.vote(CurrencyReader.read(lines)) else { return }
            haptics.notificationOccurred(.success)
            show(bill.spoken, speak: true)

        case .scene(let labels, let people):
            guard mode == .scene, Date().timeIntervalSince(lastSceneSpokenAt) > 3.5 else { return }
            let sentence = [SceneDescriber.describePeople(centers: people), SceneDescriber.describe(labels)]
                .compactMap { $0 }
                .joined(separator: " ")
            guard !sentence.isEmpty, sentence != lastScene else { return }
            lastScene = sentence
            lastSceneSpokenAt = Date()
            show(sentence, speak: true)

        case .light(let level):
            guard mode == .light else { return }
            lightLevel = level
            tone.frequency = LightMeter.frequency(for: level)
            output = LightMeter.describe(level)
        }
    }

    private func show(_ text: String, speak: Bool) {
        output = text
        if speak { speaker.say(text) }
    }
}
