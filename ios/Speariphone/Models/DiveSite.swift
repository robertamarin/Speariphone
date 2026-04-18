//
//  DiveSite.swift
//  Speariphone
//

import Foundation
import CoreLocation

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

struct DiveSite: Identifiable, Codable, Hashable {
    let id: String
    let name: String
    let shortName: String
    let region: DiveRegion
    let latitude: Double
    let longitude: Double
    let difficulty: DiveDifficulty
    let averageVisibilityFt: Int
    let maxDepthFt: Int
    let entryType: EntryType
    let summary: String
    let targetSpecies: [String]
    let hazards: [String]
    let bestSeason: [Month]
    /// NOAA tide station id (nearest). Used for tide predictions.
    let tideStationID: String

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    enum EntryType: String, Codable, CaseIterable {
        case beach = "Beach"
        case boat = "Boat"
        case kayak = "Kayak"
        case shore = "Shore"
        case cove = "Cove"
    }

    enum Month: Int, Codable, CaseIterable {
        case jan = 1, feb, mar, apr, may, jun, jul, aug, sep, oct, nov, dec
        var short: String {
            ["", "Jan","Feb","Mar","Apr","May","Jun","Jul","Aug","Sep","Oct","Nov","Dec"][rawValue]
        }
    }
}
