//
//  DiveSite.swift
//  Speariphone
//
//  A dive/spearfishing site mapped to every real-world sensor that feeds
//  our conditions pipeline: NOAA tide station, NDBC buoy, CDIP spectral
//  station, NWS gridpoint, ERDDAP oceanography grids, SCCOOS pier
//  chlorophyll station, and live cameras.
//

import Foundation
import CoreLocation

// MARK: - Geography

enum DiveRegion: String, CaseIterable, Codable, Hashable {
    case northCoast = "North Coast"
    case sanFrancisco = "San Francisco"
    case centralCoast = "Central Coast"
    case bigSur = "Big Sur"
    case southCentral = "South Central"
    case losAngeles = "Los Angeles"
    case orangeCounty = "Orange County"
    case sanDiego = "San Diego"
    case channelIslands = "Channel Islands"

    var color: String {
        switch self {
        case .northCoast:      return "#0891b2"
        case .sanFrancisco:    return "#0ea5e9"
        case .centralCoast:    return "#14b8a6"
        case .bigSur:          return "#22c55e"
        case .southCentral:    return "#84cc16"
        case .losAngeles:      return "#f59e0b"
        case .orangeCounty:    return "#f97316"
        case .sanDiego:        return "#ef4444"
        case .channelIslands:  return "#a855f7"
        }
    }
}

// MARK: - Compass

/// 8-point compass direction. Keeps the React app's enum small and explicit
/// so we can compute exposure without reinventing a degree parser for every
/// site entry.
enum Compass: String, Codable, Hashable, CaseIterable {
    case N, NE, E, SE, S, SW, W, NW, ALL

    var degrees: Double {
        switch self {
        case .N:  return 0
        case .NE: return 45
        case .E:  return 90
        case .SE: return 135
        case .S:  return 180
        case .SW: return 225
        case .W:  return 270
        case .NW: return 315
        case .ALL: return 0 // handled specially in scoring
        }
    }
}

// MARK: - Bottom types

/// Physical bottom composition. Drives sediment-lift thresholds in the
/// surge model and baseline visibility bands in the scoring model.
enum BottomType: String, Codable, Hashable, CaseIterable {
    case kelp
    case reef
    case rock
    case sand
    case pier
}

// MARK: - Entry / Difficulty (UI metadata)

enum DiveDifficulty: String, Codable, CaseIterable, Hashable {
    case beginner = "Beginner"
    case intermediate = "Intermediate"
    case advanced = "Advanced"
    case expert = "Expert"

    var symbol: String {
        switch self {
        case .beginner:     return "1.circle.fill"
        case .intermediate: return "2.circle.fill"
        case .advanced:     return "3.circle.fill"
        case .expert:       return "exclamationmark.triangle.fill"
        }
    }
}

enum DiveEntryType: String, Codable, CaseIterable {
    case beach = "Beach"
    case boat = "Boat"
    case kayak = "Kayak"
    case shore = "Shore"
    case cove = "Cove"
}

enum DiveMonth: Int, Codable, CaseIterable {
    case jan = 1, feb, mar, apr, may, jun, jul, aug, sep, oct, nov, dec
    var short: String {
        ["", "Jan","Feb","Mar","Apr","May","Jun","Jul","Aug","Sep","Oct","Nov","Dec"][rawValue]
    }
}

// MARK: - Cameras

struct SiteCamera: Codable, Hashable, Identifiable {
    var id: String { url }
    let name: String
    let url: String
    /// Optional: provider label (Surfline, HDOnTap, explore.org, etc.)
    let provider: String?
    /// Optional: short explanation of what the cam shows.
    let note: String?

    init(name: String, url: String, provider: String? = nil, note: String? = nil) {
        self.name = name
        self.url = url
        self.provider = provider
        self.note = note
    }
}

// MARK: - DiveSite

/// A California dive site with its complete sensor graph.
///
/// Every site is pinned to the NEAREST real-world data source for each
/// axis of the model: tide station, wave buoy, wind/weather grid, SST/Chl
/// grid, pier chlorophyll sampler, and upwelling climatology dataset.
struct DiveSite: Identifiable, Codable, Hashable {
    // Identity
    let id: String
    let name: String
    let shortName: String
    let county: String
    let region: DiveRegion
    let latitude: Double
    let longitude: Double

    // Hydrography
    let orientation: Compass                 // direction the coastline FACES
    let exposedSwellDirs: [Compass]          // swell windows that pummel the site
    let shelteredSwellDirs: [Compass]        // blocked swell windows
    let structure: [BottomType]              // bottom composition mix
    let depthRangeFt: ClosedRange<Int>       // shallow to deep

    // Real-world sensor mappings (all optional so sites without a sensor
    // still compile cleanly).
    let tideStationID: String                // NOAA CO-OPS station
    let ndbcBuoy: String?                    // NDBC realtime buoy
    let cdipStation: String?                 // CDIP spectral station
    let nwsGridOffice: String?               // NWS office identifier
    let nwsGridX: Int?
    let nwsGridY: Int?
    let erddapLat: Double                    // grid point for OISST/VIIRS/etc
    let erddapLng: Double
    let upwellingDataset: String             // PFEL dataset id
    let shoreStation: String?                // SCCOOS pier station code
    let nearRiverMouth: Bool                 // amplifies rainfall penalty

    // UI metadata (labels + presentation only, not used by scoring)
    let difficulty: DiveDifficulty
    let maxDepthFt: Int
    let entryType: DiveEntryType
    let summary: String
    let targetSpecies: [String]
    let hazards: [String]
    let bestSeason: [DiveMonth]

    // Live cameras
    let cameras: [SiteCamera]

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    /// Mid-depth-ish dive depth in meters. Used by the surge model.
    /// Weighted toward the shallow end because most spearfishing happens
    /// in the shallower third of a site's range.
    var typicalDiveDepthM: Double {
        let shallow = Double(depthRangeFt.lowerBound) * 0.3048
        let deep = Double(depthRangeFt.upperBound) * 0.3048
        return max(3, shallow + (deep - shallow) * 0.25)
    }

    /// The React app's baseline "good day" visibility by bottom type,
    /// averaged over this site's structure mix. Calibrated against Scripps
    /// PIERVIZ ground truth where typical SoCal is 10-13 ft.
    var baselineVisibilityFt: Double {
        let base: [BottomType: Double] = [
            .kelp: 26, .reef: 22, .rock: 20, .sand: 16, .pier: 14,
        ]
        guard !structure.isEmpty else { return 20 }
        let sum = structure.reduce(0.0) { $0 + (base[$1] ?? 20) }
        return sum / Double(structure.count)
    }

    /// Integer form used by older UI code. Treat as a hint only — the live
    /// model computes real visibility per-hour.
    var averageVisibilityFt: Int { Int(baselineVisibilityFt.rounded()) }
}
