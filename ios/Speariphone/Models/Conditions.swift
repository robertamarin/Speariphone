//
//  Conditions.swift
//  Speariphone
//
//  SiteConditions is the live snapshot rendered by every view. It is
//  populated by ConditionsStore from real sources (NDBC, NOAA CO-OPS,
//  SCCOOS, ERDDAP, NWS, Open-Meteo) with explicit provenance on every
//  field so the UI can show the diver WHERE each number came from.
//

import Foundation

// MARK: - Source provenance

enum DataSource: String, Codable, Hashable {
    case ndbcBuoy = "NDBC Buoy"
    case sccoosPier = "SCCOOS Pier"
    case scrippsAnchor = "Scripps Anchor"
    case cdip = "CDIP"
    case noaaCoops = "NOAA CO-OPS"
    case nwsGrid = "NWS Forecast"
    case erddapOISST = "NOAA OISST"
    case erddapVIIRS = "NOAA VIIRS Chl"
    case erddapUpwelling = "PFEL Upwelling"
    case openMeteo = "Open-Meteo"
    case inferred = "Modeled"
    case unavailable = "—"
}

enum DataConfidence: String, Codable, Hashable {
    case high, medium, low, unknown
}

/// Carries a value + where it came from + how fresh it is. Using this
/// wrapper keeps every field honest in the UI.
struct Sourced<T: Codable & Hashable>: Codable, Hashable {
    let value: T
    let source: DataSource
    let confidence: DataConfidence
    let observedAt: Date?

    init(_ value: T, source: DataSource, confidence: DataConfidence = .medium, observedAt: Date? = nil) {
        self.value = value
        self.source = source
        self.confidence = confidence
        self.observedAt = observedAt
    }
}

// MARK: - Live site conditions snapshot

struct SiteConditions: Codable, Hashable {
    let siteID: String
    let updated: Date

    // Ocean
    let waterTempF: Double
    let waterTempSource: DataSource
    let swellHeightFt: Double
    let swellPeriodSec: Double
    let swellDirectionDeg: Double
    let swellSource: DataSource
    let windWaveHeightFt: Double
    let waveHeightFt: Double

    // Atmosphere
    let airTempF: Double
    let windSpeedMph: Double
    let windDirectionDeg: Double
    let windSource: DataSource
    /// Optional: NWS/NDBC gust. We do NOT fabricate this any more.
    let windGustMph: Double?
    /// Optional: only populated when NWS or Open-Meteo returns a real value.
    let cloudCoverPct: Int?
    let precipitationInHr: Double
    /// Optional UV (Open-Meteo forecast stream). Nil if not available.
    let uvIndex: Double?

    // Oceanography (deep layer)
    let chlorophyllUgL: Double?
    let chlorophyllSource: DataSource
    let pierChlorophyllUgL: Double?
    let pierChlorophyllAgeHours: Double?
    let upwellingIndex: Double?

    // Derived
    let visibilityFt: Int
    let visibilitySource: DataSource
    let visibilityConfidence: DataConfidence
    let visibilityDetail: String
    let fishProbability: Double     // 0.0 - 1.0
    let divingScore: Double         // 0.0 - 1.0 overall opportunity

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

    /// Human-readable summary of which sources fed this snapshot.
    var sourceSummary: String {
        var parts: [String] = []
        if swellSource != .unavailable { parts.append(swellSource.rawValue) }
        if waterTempSource != swellSource, waterTempSource != .unavailable {
            parts.append(waterTempSource.rawValue)
        }
        if visibilitySource == .scrippsAnchor { parts.append("Scripps Pier") }
        if chlorophyllSource == .sccoosPier { parts.append("SCCOOS pier") }
        return parts.isEmpty ? "Modeled" : parts.joined(separator: " + ")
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

/// A single hour of a multi-day forecast (still derived from Open-Meteo
/// because free hourly oceanographic forecasts are scarce outside of it).
/// The current-hour snapshot is overwritten by real live sources.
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
