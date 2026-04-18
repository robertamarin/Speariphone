//
//  Conditions.swift
//  Speariphone
//

import Foundation

/// Snapshot of ocean + weather conditions for a dive site.
struct SiteConditions: Codable, Hashable {
    let siteID: String
    let updated: Date

    // Ocean
    let waterTempF: Double          // surface water temperature
    let swellHeightFt: Double       // primary swell height
    let swellPeriodSec: Double      // primary swell period
    let swellDirectionDeg: Double   // compass direction (from)
    let windWaveHeightFt: Double
    let waveHeightFt: Double        // combined significant wave height

    // Atmosphere
    let airTempF: Double
    let windSpeedMph: Double
    let windDirectionDeg: Double
    let windGustMph: Double
    let cloudCoverPct: Int
    let precipitationInHr: Double
    let uvIndex: Double

    // Derived
    let visibilityFt: Int           // computed from swell + rain + site baseline
    let fishProbability: Double     // 0.0 - 1.0
    let divingScore: Double         // 0.0 - 1.0 overall dive quality

    var fishProbabilityPct: Int { Int((fishProbability * 100).rounded()) }
    var divingScorePct: Int { Int((divingScore * 100).rounded()) }

    var quality: DiveQuality {
        switch divingScore {
        case 0.80...: return .epic
        case 0.60..<0.80: return .good
        case 0.40..<0.60: return .fair
        case 0.20..<0.40: return .poor
        default: return .blownOut
        }
    }
}

enum DiveQuality: String, Codable {
    case epic = "Epic"
    case good = "Good"
    case fair = "Fair"
    case poor = "Poor"
    case blownOut = "Blown Out"

    var hex: String {
        switch self {
        case .epic:     return "#22c55e"
        case .good:     return "#84cc16"
        case .fair:     return "#eab308"
        case .poor:     return "#f97316"
        case .blownOut: return "#ef4444"
        }
    }

    var description: String {
        switch self {
        case .epic:     return "Glass conditions. Send it."
        case .good:     return "Solid window. Get out there."
        case .fair:     return "Diveable, watch the surge."
        case .poor:     return "Marginal. Experienced only."
        case .blownOut: return "Sit this one out."
        }
    }
}

/// A single hour of a multi-day forecast.
struct ForecastHour: Codable, Hashable, Identifiable {
    var id: Date { time }
    let time: Date
    let waveHeightFt: Double
    let swellHeightFt: Double
    let swellPeriodSec: Double
    let windSpeedMph: Double
    let windDirectionDeg: Double
    let waterTempF: Double
    let airTempF: Double
    let precipitationInHr: Double
    let visibilityFt: Int
    let fishProbability: Double
    let divingScore: Double
}

/// One tide extrema point (high or low).
struct TideEvent: Codable, Hashable, Identifiable {
    var id: Date { time }
    let time: Date
    let heightFt: Double
    let type: TideType

    enum TideType: String, Codable {
        case high = "H"
        case low = "L"
    }
}
