import CoreVideo
import Foundation
import Vision

enum AnalysisResult {
    case text([String])
    case fullText([String])
    case money([String])
    case scene([Classification], peopleCenters: [Double])
    case light(Double)
}

/// Runs the right Vision request for the current mode on camera frames, throttled per mode.
/// Called on the camera's video queue; everything here stays on that queue.
final class FrameAnalyzer {
    var onResult: ((AnalysisResult) -> Void)?

    private let lock = NSLock()
    private var _mode: AssistMode = .text
    private var _readAllRequested = false
    private var lastRun = Date.distantPast

    var mode: AssistMode {
        get { lock.withLock { _mode } }
        set { lock.withLock { _mode = newValue } }
    }

    /// Read every line on the next frame, without waiting for the text to stabilize.
    func requestFullRead() {
        lock.withLock { _readAllRequested = true }
    }

    func analyze(_ pixelBuffer: CVPixelBuffer) {
        let (mode, readAll) = lock.withLock { () -> (AssistMode, Bool) in
            let flag = _readAllRequested
            _readAllRequested = false
            return (_mode, flag)
        }
        let now = Date()
        guard readAll || now.timeIntervalSince(lastRun) >= mode.analysisInterval else { return }
        lastRun = now

        if readAll {
            onResult?(.fullText(recognizeText(pixelBuffer, accurate: true, languageCorrection: true)))
            return
        }
        switch mode {
        case .text:
            onResult?(.text(recognizeText(pixelBuffer, accurate: true, languageCorrection: true)))
        case .money:
            onResult?(.money(recognizeText(pixelBuffer, accurate: true, languageCorrection: false)))
        case .scene:
            let (labels, people) = classify(pixelBuffer)
            onResult?(.scene(labels, peopleCenters: people))
        case .light:
            onResult?(.light(LightMeter.level(Self.lumaSamples(pixelBuffer))))
        }
    }

    private func recognizeText(_ buffer: CVPixelBuffer, accurate: Bool, languageCorrection: Bool) -> [String] {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = accurate ? .accurate : .fast
        request.usesLanguageCorrection = languageCorrection
        let handler = VNImageRequestHandler(cvPixelBuffer: buffer, orientation: .up, options: [:])
        try? handler.perform([request])
        let observations = request.results ?? []
        // Reading order: top to bottom, then left to right. Vision's origin is bottom-left.
        let sorted = observations.sorted {
            abs($0.boundingBox.midY - $1.boundingBox.midY) > 0.02
                ? $0.boundingBox.midY > $1.boundingBox.midY
                : $0.boundingBox.minX < $1.boundingBox.minX
        }
        return sorted.compactMap { $0.topCandidates(1).first?.string }
    }

    private func classify(_ buffer: CVPixelBuffer) -> ([Classification], [Double]) {
        let classify = VNClassifyImageRequest()
        let humans = VNDetectHumanRectanglesRequest()
        humans.upperBodyOnly = false
        let handler = VNImageRequestHandler(cvPixelBuffer: buffer, orientation: .up, options: [:])
        try? handler.perform([classify, humans])
        let labels = (classify.results ?? []).prefix(40).map {
            Classification(identifier: $0.identifier, confidence: $0.confidence)
        }
        let people = (humans.results ?? [])
            .filter { $0.confidence > 0.5 }
            .map { Double($0.boundingBox.midX) }
        return (Array(labels), people)
    }

    /// Samples the luma (Y) plane on a coarse grid. Thousands of reads, not millions.
    static func lumaSamples(_ buffer: CVPixelBuffer, step: Int = 16) -> [UInt8] {
        CVPixelBufferLockBaseAddress(buffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(buffer, .readOnly) }
        let planar = CVPixelBufferIsPlanar(buffer)
        guard let base = planar ? CVPixelBufferGetBaseAddressOfPlane(buffer, 0) : CVPixelBufferGetBaseAddress(buffer) else { return [] }
        let width = planar ? CVPixelBufferGetWidthOfPlane(buffer, 0) : CVPixelBufferGetWidth(buffer)
        let height = planar ? CVPixelBufferGetHeightOfPlane(buffer, 0) : CVPixelBufferGetHeight(buffer)
        let rowBytes = planar ? CVPixelBufferGetBytesPerRowOfPlane(buffer, 0) : CVPixelBufferGetBytesPerRow(buffer)
        let pixels = base.assumingMemoryBound(to: UInt8.self)
        var samples: [UInt8] = []
        samples.reserveCapacity((width / step + 1) * (height / step + 1))
        for y in stride(from: 0, to: height, by: step) {
            for x in stride(from: 0, to: width, by: step) {
                samples.append(pixels[y * rowBytes + x])
            }
        }
        return samples
    }
}
