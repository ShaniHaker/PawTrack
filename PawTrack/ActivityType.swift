import Foundation

// Common activity types shown on the Manage Activities screen.
enum ActivityType: String, CaseIterable {
    case walk = "Walk"
    case food = "Food"
    case water = "Water"
    case medicine = "Medicine"
    case vet = "Vet"
    case grooming = "Grooming"
    case play = "Play"
    case sleep = "Sleep"
    case training = "Training"

    // SF Symbol name used for this activity type.
    var symbolName: String {
        switch self {
        case .walk: return "figure.walk"
        case .food: return "fork.knife"
        case .water: return "drop.fill"
        case .medicine: return "cross.case.fill"
        case .vet: return "stethoscope"
        case .grooming: return "scissors"
        case .play: return "tennisball.fill"
        case .sleep: return "moon.zzz.fill"
        case .training: return "star.circle.fill"
        }
    }
}
