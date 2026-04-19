//
//  NWSForecastService.swift
//  Speariphone
//
//  National Weather Service gridpoint forecast. Provides hourly wind,
//  temperature, and critically a 72-hour precipitation accumulation
//  feeding the visibility model's runoff term.
//

import Foundation

struct NWSHour: Hashable {
    let time: Date
    let tempF: Double?
    let windSpeedMph: Double?
    let windDirectionDeg: Double?
    let precipProbabilityPct: Double?
    let shortForecast: String?
}

struct NWSGridSnapshot {
    let hours: [NWSHour]
    /// 72-hour rainfall sum in inches (best effort).
    let rainfall72hIn: Double?
    /// Most recent wind observation from the NWS grid.
    let currentWind: (speedMph: Double?, directionDeg: Double?)
}

actor NWSForecastService {

    func fetch(office: String, gridX: Int, gridY: Int) async -> NWSGridSnapshot? {
        // Hourly forecast. NWS requires a User-Agent header.
        let hourlyURL = URL(string: "https://api.weather.gov/gridpoints/\(office)/\(gridX),\(gridY)/forecast/hourly")!
        let gridURL = URL(string: "https://api.weather.gov/gridpoints/\(office)/\(gridX),\(gridY)")!

        async let hourly = try? await HTTP.getJSON(url: hourlyURL, extraHeaders: [
            "User-Agent": "Speariphone/1.0 (dive conditions)",
            "Accept": "application/geo+json",
        ]) as HourlyResponse?
        async let grid = try? await HTTP.getJSON(url: gridURL, extraHeaders: [
            "User-Agent": "Speariphone/1.0 (dive conditions)",
            "Accept": "application/geo+json",
        ]) as GridpointResponse?

        let (h, g) = await (hourly, grid)
        let hh = h??.properties?.periods ?? []
        let fHours: [NWSHour] = hh.compactMap { p in
            guard let start = parseTime(p.startTime) else { return nil }
            return NWSHour(
                time: start,
                tempF: p.temperature.map(Double.init),
                windSpeedMph: parseWindSpeed(p.windSpeed),
                windDirectionDeg: directionToDeg(p.windDirection),
                precipProbabilityPct: p.probabilityOfPrecipitation?.value.map(Double.init) ?? nil,
                shortForecast: p.shortForecast)
        }

        // Compute 72h rainfall from gridpoint QPF (mm) -> inches.
        var rain72: Double? = nil
        if let qpf = g??.properties?.quantitativePrecipitation?.values {
            let cutoff = Date().addingTimeInterval(-72 * 3600)
            var sumMm = 0.0
            for entry in qpf {
                if let t = entry.validTime.split(separator: "/").first.map(String.init),
                   let d = parseTime(t),
                   d >= cutoff, d <= Date(),
                   let v = entry.value {
                    sumMm += v
                }
            }
            rain72 = sumMm / 25.4
        }

        let first = fHours.first
        return NWSGridSnapshot(
            hours: fHours,
            rainfall72hIn: rain72,
            currentWind: (first?.windSpeedMph, first?.windDirectionDeg))
    }

    // MARK: Response shapes

    private struct HourlyResponse: Decodable {
        let properties: Properties?
        struct Properties: Decodable {
            let periods: [Period]?
        }
        struct Period: Decodable {
            let startTime: String
            let temperature: Int?
            let windSpeed: String?
            let windDirection: String?
            let shortForecast: String?
            let probabilityOfPrecipitation: ProbabilityOfPrecipitation?
        }
        struct ProbabilityOfPrecipitation: Decodable {
            let value: Int?
        }
    }

    private struct GridpointResponse: Decodable {
        let properties: Properties?
        struct Properties: Decodable {
            let quantitativePrecipitation: Series?
        }
        struct Series: Decodable {
            let values: [Entry]?
        }
        struct Entry: Decodable {
            let validTime: String
            let value: Double?
        }
    }

    // MARK: Helpers

    private func parseTime(_ s: String) -> Date? {
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let iso2 = ISO8601DateFormatter()
        iso2.formatOptions = [.withInternetDateTime]
        return iso.date(from: s) ?? iso2.date(from: s)
    }

    private func parseWindSpeed(_ s: String?) -> Double? {
        guard let s else { return nil }
        // "10 mph", "5 to 10 mph"
        let scanner = Scanner(string: s)
        var first: Double = 0
        if scanner.scanDouble(&first) { return first }
        return nil
    }

    /// Compass label ("NNW", "S") -> degrees.
    private func directionToDeg(_ s: String?) -> Double? {
        guard let s else { return nil }
        let map: [String: Double] = [
            "N": 0, "NNE": 22.5, "NE": 45, "ENE": 67.5,
            "E": 90, "ESE": 112.5, "SE": 135, "SSE": 157.5,
            "S": 180, "SSW": 202.5, "SW": 225, "WSW": 247.5,
            "W": 270, "WNW": 292.5, "NW": 315, "NNW": 337.5,
        ]
        return map[s.uppercased()]
    }
}
