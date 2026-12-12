import Foundation

enum LightMeter {
    /// Mean brightness of luma samples, 0 (black) to 1 (white).
    static func level(_ luma: [UInt8]) -> Double {
        guard !luma.isEmpty else { return 0 }
        let total = luma.reduce(0) { $0 + Int($1) }
        return Double(total) / Double(luma.count) / 255
    }

    /// Exponential pitch mapping (150 Hz to about 1.7 kHz), so equal changes in light sound
    /// like equal steps in pitch.
    static func frequency(for level: Double) -> Double {
        150 * pow(2, min(max(level, 0), 1) * 3.5)
    }

    static func describe(_ level: Double) -> String {
        switch level {
        case ..<0.08: return "Dark"
        case ..<0.25: return "Dim"
        case ..<0.55: return "Moderate light"
        case ..<0.8: return "Bright"
        default: return "Very bright"
        }
    }
}
