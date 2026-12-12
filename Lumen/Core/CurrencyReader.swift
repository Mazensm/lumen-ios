import Foundation

enum Denomination: Int, CaseIterable {
    case one = 1, two = 2, five = 5, ten = 10, twenty = 20, fifty = 50, hundred = 100

    var spoken: String {
        switch self {
        case .one: return "One dollar"
        case .two: return "Two dollars"
        case .five: return "Five dollars"
        case .ten: return "Ten dollars"
        case .twenty: return "Twenty dollars"
        case .fifty: return "Fifty dollars"
        case .hundred: return "One hundred dollars"
        }
    }
}

/// Identifies US banknotes from the text printed on them. US bills are all the same size and
/// color family, so they're hard to tell apart by touch, and this is a common daily need.
enum CurrencyReader {
    private static let billPhrases = ["FEDERAL RESERVE", "UNITED STATES", "IN GOD WE TRUST", "LEGAL TENDER", "THE TREASURY"]
    private static let wordValues: [String: Denomination] = [
        "ONE": .one, "TWO": .two, "FIVE": .five, "TEN": .ten, "TWENTY": .twenty, "FIFTY": .fifty,
    ]
    private static let numeralValues: [String: Denomination] = [
        "1": .one, "2": .two, "5": .five, "10": .ten, "20": .twenty, "50": .fifty, "100": .hundred,
    ]

    static func read(_ lines: [String]) -> Denomination? {
        let text = lines.joined(separator: " ").uppercased()
        // Only trust numbers when the text actually looks like a bill, not a receipt or price tag.
        guard billPhrases.contains(where: { text.contains($0) }) else { return nil }

        let tokens = text.split { !$0.isLetter && !$0.isNumber }.map(String.init)
        var scores: [Denomination: Int] = [:]
        for (index, token) in tokens.enumerated() {
            if token == "HUNDRED" {
                scores[.hundred, default: 0] += 3
            } else if let value = wordValues[token] {
                // "ONE HUNDRED" is a hundred, not a one.
                let next = index + 1 < tokens.count ? tokens[index + 1] : ""
                if value == .one && next == "HUNDRED" { continue }
                scores[value, default: 0] += 3
            } else if let value = numeralValues[token] {
                scores[value, default: 0] += 1
            }
        }

        let ranked = scores.sorted { $0.value > $1.value }
        guard let best = ranked.first, best.value >= 2 else { return nil }
        if ranked.count > 1 && ranked[1].value == best.value { return nil }
        return best.key
    }
}

/// Only announce a bill once it's been read the same way on consecutive frames, and don't
/// repeat it until the bill is taken away (several empty frames) or a different one appears.
struct CurrencyVoter {
    var requiredAgreement = 2
    var framesToClear = 4

    private var candidate: Denomination?
    private var streak = 0
    private var emptyFrames = 0
    private(set) var announced: Denomination?

    mutating func vote(_ reading: Denomination?) -> Denomination? {
        guard let reading else {
            emptyFrames += 1
            streak = 0
            candidate = nil
            if emptyFrames >= framesToClear { announced = nil }
            return nil
        }
        emptyFrames = 0
        if reading == candidate {
            streak += 1
        } else {
            candidate = reading
            streak = 1
        }
        guard streak >= requiredAgreement, reading != announced else { return nil }
        announced = reading
        return reading
    }
}
