import Foundation

enum CalculationMethod: String, CaseIterable, Codable, Identifiable {
    case MWL       = "Muslim World League"
    case ISNA      = "ISNA"
    case Egyptian  = "Egyptian"
    case Makkah    = "Makkah"
    case Karachi   = "Karachi"
    case Tehran    = "Tehran"
    case Jafari    = "Jafari"

    var id: String { rawValue }

    /// Angle below horizon for Fajr
    var fajrAngle: Double {
        switch self {
        case .MWL:      return 18.0
        case .ISNA:     return 15.0
        case .Egyptian: return 19.5
        case .Makkah:   return 18.5
        case .Karachi:  return 18.0
        case .Tehran:   return 17.7
        case .Jafari:   return 16.0
        }
    }

    /// Angle above horizon for Isha (nil = use fixed minutes instead)
    var ishaAngle: Double? {
        switch self {
        case .MWL:      return 17.0
        case .ISNA:     return 15.0
        case .Egyptian: return 17.5
        case .Makkah:   return nil
        case .Karachi:  return 18.0
        case .Tehran:   return 14.0
        case .Jafari:   return 14.0
        }
    }

    /// Fixed minutes after Maghrib for Isha (used by some methods)
    var ishaMinutes: Double? {
        switch self {
        case .Makkah: return 90.0
        default:      return nil
        }
    }

    var description: String { rawValue }
}
