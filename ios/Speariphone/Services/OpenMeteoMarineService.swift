//
//  OpenMeteoMarineService.swift
//  Speariphone
//
//  Uses Open-Meteo's free Marine + Forecast APIs. No API key required.
//  https://open-meteo.com/
//

import Foundation

struct OpenMeteoResponse {
    let hourlyTimes: [Date]
    let waveHeightM: [Double]
    let swellHeightM: [Double]
    let swellPeriodS: [Double]
    let swellDirectionDeg: [Double]
    let waterTempC: [Double]
    let airTempC: [Double]
    let windSpeedKmh: [Double]
    let windDirectionDeg: [Double]
    let precipitationMm: [Double]

    func toForecastHours(site: DiveSite, engine: FishProbabilityEngine) -> [ForecastHour] {
        let count = min(hourlyTimes.count, 168)
        var out: [ForecastHour] = []
        out.reserveCapacity(count)
        for i in 0..<count {
            let wave = (waveHeightM.indices.contains(i) ? waveHeightM[i] : 0) * 3.28084
            let swell = (swellHeightM.indices.contains(i) ? swellHeightM[i] : 0) * 3.28084
            let period = swellPeriodS.indices.contains(i) ? swellPeriodS[i] : 0
            let waterC = waterTempC.indices.contains(i) ? waterTempC[i] : 14
            let airC = airTempC.indices.contains(i) ? airTempC[i] : 18
            let windKmh = windSpeedKmh.indices.contains(i) ? windSpeedKmh[i] : 0
            let windDir = windDirectionDeg.indices.contains(i) ? windDirectionDeg[i] : 0
            let precipMm = precipitationMm.indices.contains(i) ? precipitationMm[i] : 0

            let waterF = waterC * 9 / 5 + 32
            let airF = airC * 9 / 5 + 32
            let windMph = windKmh * 0.621371
            let precipIn = precipMm / 25.4

            let vis = engine.estimateVisibility(site: site,
                                                swellFt: swell,
                                                periodS: period,
                                                precipIn: precipIn)
            let score = engine.divingScore(site: site, swellFt: swell,
                                           waveFt: wave,
                                           windMph: windMph,
                                           precipIn: precipIn,
                                           visibilityFt: vis)
            let fishP = engine.fishProbability(site: site,
                                               time: hourlyTimes[i],
                                               waterTempF: waterF,
                                               visibilityFt: vis,
                                               swellFt: swell,
                                               windMph: windMph)
            out.append(ForecastHour(
                time: hourlyTimes[i],
                waveHeightFt: wave,
                swellHeightFt: swell,
                swellPeriodSec: period,
                windSpeedMph: windMph,
                windDirectionDeg: windDir,
                waterTempF: waterF,
                airTempF: airF,
                precipitationInHr: precipIn,
                visibilityFt: vis,
                fishProbability: fishP,
                divingScore: score))
        }
        return out
    }
}

actor OpenMeteoMarineService {

    func fetch(lat: Double, lon: Double) async throws -> OpenMeteoResponse {
        async let marine: MarineRaw = fetchMarine(lat: lat, lon: lon)
        async let weather: WeatherRaw = fetchWeather(lat: lat, lon: lon)
        let (m, w) = try await (marine, weather)
        return merge(marine: m, weather: w)
    }

    // MARK: - Marine

    private struct MarineRaw: Decodable {
        let hourly: Hourly
        struct Hourly: Decodable {
            let time: [String]
            let wave_height: [Double?]?
            let swell_wave_height: [Double?]?
            let swell_wave_period: [Double?]?
            let swell_wave_direction: [Double?]?
            let sea_surface_temperature: [Double?]?
        }
    }

    private func fetchMarine(lat: Double, lon: Double) async throws -> MarineRaw {
        var c = URLComponents(string: "https://marine-api.open-meteo.com/v1/marine")!
        c.queryItems = [
            .init(name: "latitude", value: String(lat)),
            .init(name: "longitude", value: String(lon)),
            .init(name: "hourly", value: "wave_height,swell_wave_height,swell_wave_period,swell_wave_direction,sea_surface_temperature"),
            .init(name: "timezone", value: "UTC"),
            .init(name: "forecast_days", value: "7"),
        ]
        return try await HTTP.getJSON(url: c.url!)
    }

    // MARK: - Weather

    private struct WeatherRaw: Decodable {
        let hourly: Hourly
        struct Hourly: Decodable {
            let time: [String]
            let temperature_2m: [Double?]?
            let wind_speed_10m: [Double?]?
            let wind_direction_10m: [Double?]?
            let precipitation: [Double?]?
        }
    }

    private func fetchWeather(lat: Double, lon: Double) async throws -> WeatherRaw {
        var c = URLComponents(string: "https://api.open-meteo.com/v1/forecast")!
        c.queryItems = [
            .init(name: "latitude", value: String(lat)),
            .init(name: "longitude", value: String(lon)),
            .init(name: "hourly", value: "temperature_2m,wind_speed_10m,wind_direction_10m,precipitation"),
            .init(name: "temperature_unit", value: "celsius"),
            .init(name: "wind_speed_unit", value: "kmh"),
            .init(name: "precipitation_unit", value: "mm"),
            .init(name: "timezone", value: "UTC"),
            .init(name: "forecast_days", value: "7"),
        ]
        return try await HTTP.getJSON(url: c.url!)
    }

    // MARK: - Merge

    private func merge(marine: MarineRaw, weather: WeatherRaw) -> OpenMeteoResponse {
        let isoFmt = ISO8601DateFormatter()
        isoFmt.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let alt = ISO8601DateFormatter()
        alt.formatOptions = [.withInternetDateTime]
        let plain = DateFormatter()
        plain.dateFormat = "yyyy-MM-dd'T'HH:mm"
        plain.timeZone = TimeZone(secondsFromGMT: 0)

        func parse(_ s: String) -> Date {
            if let d = isoFmt.date(from: s) { return d }
            if let d = alt.date(from: s) { return d }
            if let d = plain.date(from: s) { return d }
            return Date()
        }

        let times = marine.hourly.time.map(parse)
        let waves = (marine.hourly.wave_height ?? []).map { $0 ?? 0 }
        let swellH = (marine.hourly.swell_wave_height ?? []).map { $0 ?? 0 }
        let swellP = (marine.hourly.swell_wave_period ?? []).map { $0 ?? 0 }
        let swellD = (marine.hourly.swell_wave_direction ?? []).map { $0 ?? 0 }
        let waterC = (marine.hourly.sea_surface_temperature ?? []).map { $0 ?? 14 }

        let airC = (weather.hourly.temperature_2m ?? []).map { $0 ?? 18 }
        let wind = (weather.hourly.wind_speed_10m ?? []).map { $0 ?? 0 }
        let windDir = (weather.hourly.wind_direction_10m ?? []).map { $0 ?? 0 }
        let precip = (weather.hourly.precipitation ?? []).map { $0 ?? 0 }

        return OpenMeteoResponse(
            hourlyTimes: times,
            waveHeightM: waves,
            swellHeightM: swellH,
            swellPeriodS: swellP,
            swellDirectionDeg: swellD,
            waterTempC: waterC,
            airTempC: airC,
            windSpeedKmh: wind,
            windDirectionDeg: windDir,
            precipitationMm: precip)
    }
}

enum HTTP {
    /// JSON decode with default Accept header.
    static func getJSON<T: Decodable>(url: URL) async throws -> T {
        try await getJSON(url: url, extraHeaders: [:])
    }

    /// JSON decode with caller-supplied headers (User-Agent, Accept, etc).
    static func getJSON<T: Decodable>(url: URL, extraHeaders: [String: String]) async throws -> T {
        var req = URLRequest(url: url)
        req.timeoutInterval = 20
        if extraHeaders["Accept"] == nil {
            req.setValue("application/json", forHTTPHeaderField: "Accept")
        }
        for (k, v) in extraHeaders {
            req.setValue(v, forHTTPHeaderField: k)
        }
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw NSError(domain: "HTTP", code: -1,
                          userInfo: [NSLocalizedDescriptionKey: "Bad server response."])
        }
        return try JSONDecoder().decode(T.self, from: data)
    }

    /// Plain-text GET (used for NDBC realtime2 text, ERDDAP CSV, SCCOOS CSV).
    static func getText(url: URL) async throws -> String {
        var req = URLRequest(url: url)
        req.timeoutInterval = 20
        req.setValue("text/plain, text/csv, */*", forHTTPHeaderField: "Accept")
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw NSError(domain: "HTTP", code: -1,
                          userInfo: [NSLocalizedDescriptionKey: "Bad server response."])
        }
        return String(data: data, encoding: .utf8) ?? ""
    }
}
