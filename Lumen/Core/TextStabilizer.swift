import Foundation

/// Live OCR returns slightly different text on every frame, and a reading app that speaks
/// every frame is unusable. This waits until the same text has been seen on several recent
/// frames, and stays quiet if it's basically what was already spoken.
struct TextStabilizer {
    var requiredFrames = 3
    var window = 5
    /// How similar a frame must be to count as "the same text" (word-set Jaccard).
    var stableSimilarity = 0.7
    /// Above this similarity to the last spoken text, don't repeat it.
    var repeatSimilarity = 0.6

    private var recent: [Set<String>] = []
    private var lastSpokenWords: Set<String>?
    private(set) var lastSpoken: String?

    /// Feed one frame's recognized lines. Returns text to speak, or nil.
    mutating func ingest(_ lines: [String]) -> String? {
        let cleaned = lines
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { $0.filter(\.isLetter).count >= 2 }
        let text = cleaned.joined(separator: "\n")
        let words = Self.words(text)

        recent.append(words)
        if recent.count > window { recent.removeFirst(recent.count - window) }
        guard !words.isEmpty else { return nil }

        let agreeing = recent.filter { Self.similarity($0, words) >= stableSimilarity }.count
        guard agreeing >= requiredFrames else { return nil }
        if let lastSpokenWords, Self.similarity(lastSpokenWords, words) >= repeatSimilarity { return nil }

        lastSpoken = text
        lastSpokenWords = words
        return text
    }

    mutating func reset() {
        recent.removeAll()
        lastSpoken = nil
        lastSpokenWords = nil
    }

    static func words(_ text: String) -> Set<String> {
        Set(text.lowercased().split { !$0.isLetter && !$0.isNumber }.map(String.init))
    }

    static func similarity(_ a: Set<String>, _ b: Set<String>) -> Double {
        if a.isEmpty && b.isEmpty { return 1 }
        return Double(a.intersection(b).count) / Double(a.union(b).count)
    }
}
