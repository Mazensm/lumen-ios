import Foundation

enum AssistMode: String, CaseIterable, Identifiable {
    case text, money, scene, light

    var id: String { rawValue }

    var title: String {
        switch self {
        case .text: return "Text"
        case .money: return "Money"
        case .scene: return "Scene"
        case .light: return "Light"
        }
    }

    var systemImage: String {
        switch self {
        case .text: return "text.viewfinder"
        case .money: return "dollarsign.circle"
        case .scene: return "eye"
        case .light: return "lightbulb"
        }
    }

    /// Spoken when the mode is selected, so VoiceOver and non-VoiceOver users both know what to do.
    var spokenHint: String {
        switch self {
        case .text: return "Text. Point the camera at a sign, label or page. New text is read aloud."
        case .money: return "Money. Hold a US bill about 20 centimeters from the camera."
        case .scene: return "Scene. Sweep the camera slowly to hear what's around you and where people are."
        case .light: return "Light. The tone gets higher as it gets brighter. Useful for finding windows or lights left on."
        }
    }

    /// Minimum seconds between analyses. Vision is expensive; light is cheap.
    var analysisInterval: TimeInterval {
        switch self {
        case .text: return 0.4
        case .money: return 0.3
        case .scene: return 1.0
        case .light: return 0.1
        }
    }
}
