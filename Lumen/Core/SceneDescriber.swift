import Foundation

struct Classification: Equatable {
    var identifier: String
    var confidence: Float
}

/// Turns Vision's image classifications into a short, natural sentence.
enum SceneDescriber {
    /// Labels too broad to be useful on their own. Used only if nothing more specific is found.
    static let broad: Set<String> = [
        "animal", "mammal", "canine", "feline", "vehicle", "plant", "food", "structure", "material",
        "textile", "furniture", "people", "adult", "consumer_electronics", "conveyance", "machine", "art",
        "liquid", "container", "tool", "wood_processed", "interior_room", "outdoor",
    ]

    static func describe(_ classifications: [Classification], threshold: Float = 0.3, limit: Int = 3) -> String? {
        let confident = classifications
            .filter { $0.confidence >= threshold }
            .sorted { $0.confidence > $1.confidence }
        let specific = confident.filter { !broad.contains($0.identifier) }
        let chosen = (specific.isEmpty ? confident : specific).prefix(limit).map { humanize($0.identifier) }
        var unique: [String] = []
        for label in chosen where !unique.contains(label) { unique.append(label) }
        guard !unique.isEmpty else { return nil }
        return "Possibly \(list(unique))."
    }

    /// Where people are, from the horizontal centers (0 = left edge, 1 = right edge) of
    /// detected people. E.g. "One person ahead" or "Two people: on your left and ahead".
    static func describePeople(centers: [Double]) -> String? {
        guard !centers.isEmpty else { return nil }
        let places = centers.sorted().map { x -> String in
            if x < 0.33 { return "on your left" }
            if x > 0.67 { return "on your right" }
            return "ahead"
        }
        var unique: [String] = []
        for place in places where !unique.contains(place) { unique.append(place) }
        if centers.count == 1 { return "One person \(places[0])." }
        return "\(numberWord(centers.count).capitalized) people: \(list(unique))."
    }

    static func humanize(_ identifier: String) -> String {
        identifier.replacingOccurrences(of: "_", with: " ")
    }

    static func list(_ items: [String]) -> String {
        switch items.count {
        case 0: return ""
        case 1: return items[0]
        case 2: return "\(items[0]) and \(items[1])"
        default: return items.dropLast().joined(separator: ", ") + ", and " + items[items.count - 1]
        }
    }

    static func numberWord(_ n: Int) -> String {
        let words = ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten"]
        return n < words.count ? words[n] : String(n)
    }
}
