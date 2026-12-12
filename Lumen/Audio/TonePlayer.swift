import AVFoundation

/// A continuous sine tone whose pitch follows the light level.
final class TonePlayer {
    private final class State {
        var frequency: Double = 440
        var amplitude: Float = 0
        var phase: Double = 0
    }

    private let engine = AVAudioEngine()
    private let state = State()
    private var node: AVAudioSourceNode?

    var frequency: Double {
        get { state.frequency }
        set { state.frequency = newValue }
    }

    func start() {
        if node == nil {
            let sampleRate = engine.outputNode.outputFormat(forBus: 0).sampleRate
            let rate = sampleRate > 0 ? sampleRate : 44_100
            guard let format = AVAudioFormat(standardFormatWithSampleRate: rate, channels: 1) else { return }
            let state = self.state
            let source = AVAudioSourceNode(format: format) { _, _, frameCount, audioBufferList -> OSStatus in
                let buffers = UnsafeMutableAudioBufferListPointer(audioBufferList)
                let step = 2 * Double.pi * state.frequency / rate
                for frame in 0..<Int(frameCount) {
                    let sample = Float(sin(state.phase)) * state.amplitude
                    state.phase += step
                    if state.phase > 2 * Double.pi { state.phase -= 2 * Double.pi }
                    for buffer in buffers {
                        let samples = UnsafeMutableBufferPointer<Float>(buffer)
                        samples[frame] = sample
                    }
                }
                return noErr
            }
            engine.attach(source)
            engine.connect(source, to: engine.mainMixerNode, format: format)
            node = source
        }
        state.amplitude = 0.25
        if !engine.isRunning { try? engine.start() }
    }

    func stop() {
        state.amplitude = 0
        engine.pause()
    }
}
