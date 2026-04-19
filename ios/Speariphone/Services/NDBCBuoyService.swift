//
//  NDBCBuoyService.swift
//  Speariphone
//
//  NOAA NDBC (National Data Buoy Center) realtime text feed parser.
//  Returns the single most recent observation from a given buoy.
//
//  Endpoints:
//    https://www.ndbc.noaa.gov/data/realtime2/{id}.txt   (standard)
//    https://www.ndbc.noaa.gov/data/realtime2/{id}.spec  (spectral)
//
//  Columns (standard):
//    YY  MM DD hh mm WDIR WSPD GST  WVHT  DPD APD MWD  PRES  ATMP WTMP ...
//
//  Columns (spectral):
//    YY  MM DD hh mm WVHT  SwH  SwP  WWH  WWP  SwD WWD  STEEPNESS  APD MWD
//
//  No API key. No CORS issue on iOS.
//

import Foundation

struct NDBCObservation: Hashable {
    let time: Date?
    /// Significant wave height, meters (standard) or swell height (spec).
    let waveHeightM: Double?
    /// Dominant / peak period, seconds.
    let dominantPeriodS: Double?
    /// Average period, seconds.
    let averagePeriodS: Double?
    /// Wave direction, degrees.
    let waveDirectionDeg: Double?
    /// Swell-only height in meters (spectral feed).
    let swellHeightM: Double?
    /// Swell period, seconds (spectral).
    let swellPeriodS: Double?
    /// Swell direction label ("N", "WNW", ...) from spectral feed.
    let swellDirection: String?

    /// Wind speed, m/s.
    let windSpeedMps: Double?
    var windSpeedKts: Double? { windSpeedMps.map { $0 * 1.94384 } }
    let windDirectionDeg: Double?
    /// Peak gust, m/s.
    let windGustMps: Double?
    var windGustKts: Double? { windGustMps.map { $0 * 1.94384 } }

    let airTempC: Double?
    let waterTempC: Double?
    var waterTempF: Double? { waterTempC.map { $0 * 9 / 5 + 32 } }
    let pressureMb: Double?
}

actor NDBCBuoyService {

    /// Fetch the most recent standard-observation row from a buoy.
    func fetchLatest(stationId: String) async -> NDBCObservation? {
        let url = URL(string: "https://www.ndbc.noaa.gov/data/realtime2/\(stationId).txt")!
        guard let text = try? await HTTP.getText(url: url) else { return nil }
        return parseStandard(text)
    }

    /// Fetch the most recent spectral row (swell height/period/direction).
    func fetchSpectral(stationId: String) async -> NDBCObservation? {
        let url = URL(string: "https://www.ndbc.noaa.gov/data/realtime2/\(stationId).spec")!
        guard let text = try? await HTTP.getText(url: url) else { return nil }
        return parseSpectral(text)
    }

    /// Merged: prefers spectral swell where present, standard for wind/temp.
    func fetchMerged(stationId: String) async -> NDBCObservation? {
        async let std = fetchLatest(stationId: stationId)
        async let spec = fetchSpectral(stationId: stationId)
        let (s, sp) = await (std, spec)
        guard s != nil || sp != nil else { return nil }
        return NDBCObservation(
            time: s?.time ?? sp?.time,
            waveHeightM: s?.waveHeightM ?? sp?.waveHeightM,
            dominantPeriodS: s?.dominantPeriodS ?? sp?.swellPeriodS,
            averagePeriodS: s?.averagePeriodS,
            waveDirectionDeg: s?.waveDirectionDeg,
            swellHeightM: sp?.swellHeightM ?? s?.waveHeightM,
            swellPeriodS: sp?.swellPeriodS ?? s?.dominantPeriodS,
            swellDirection: sp?.swellDirection,
            windSpeedMps: s?.windSpeedMps,
            windDirectionDeg: s?.windDirectionDeg,
            windGustMps: s?.windGustMps,
            airTempC: s?.airTempC,
            waterTempC: s?.waterTempC,
            pressureMb: s?.pressureMb)
    }

    // MARK: Parsing

    private func parseStandard(_ text: String) -> NDBCObservation? {
        guard let row = firstDataRow(text) else { return nil }
        let f = row
        // YY MM DD hh mm WDIR WSPD GST WVHT DPD APD MWD PRES ATMP WTMP DEWP VIS PTDY TIDE
        let time = parseTime(year: f.safe(0), month: f.safe(1), day: f.safe(2),
                             hour: f.safe(3), minute: f.safe(4))
        return NDBCObservation(
            time: time,
            waveHeightM: num(f.safe(8)),
            dominantPeriodS: num(f.safe(9)),
            averagePeriodS: num(f.safe(10)),
            waveDirectionDeg: num(f.safe(11)),
            swellHeightM: nil,
            swellPeriodS: nil,
            swellDirection: nil,
            windSpeedMps: num(f.safe(6)),
            windDirectionDeg: num(f.safe(5)),
            windGustMps: num(f.safe(7)),
            airTempC: num(f.safe(13)),
            waterTempC: num(f.safe(14)),
            pressureMb: num(f.safe(12)))
    }

    private func parseSpectral(_ text: String) -> NDBCObservation? {
        guard let row = firstDataRow(text) else { return nil }
        let f = row
        // YY MM DD hh mm WVHT SwH SwP WWH WWP SwD WWD STEEPNESS APD MWD
        let time = parseTime(year: f.safe(0), month: f.safe(1), day: f.safe(2),
                             hour: f.safe(3), minute: f.safe(4))
        return NDBCObservation(
            time: time,
            waveHeightM: num(f.safe(5)),
            dominantPeriodS: num(f.safe(7)),
            averagePeriodS: num(f.safe(13)),
            waveDirectionDeg: num(f.safe(14)),
            swellHeightM: num(f.safe(6)),
            swellPeriodS: num(f.safe(7)),
            swellDirection: f.safe(10),
            windSpeedMps: nil,
            windDirectionDeg: nil,
            windGustMps: nil,
            airTempC: nil,
            waterTempC: nil,
            pressureMb: nil)
    }

    private func firstDataRow(_ text: String) -> [String]? {
        // Skip lines starting with '#' (headers) and return the first
        // row of whitespace-separated values.
        for raw in text.split(whereSeparator: { $0 == "\n" || $0 == "\r" }) {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.isEmpty || line.hasPrefix("#") { continue }
            let fields = line.split(whereSeparator: { $0 == " " || $0 == "\t" }).map { String($0) }
            if !fields.isEmpty { return fields }
        }
        return nil
    }

    /// Parse NDBC's "MM" (missing) sentinels to nil.
    private func num(_ s: String?) -> Double? {
        guard let s, s != "MM", s != "999", s != "99.00", s != "9999.0" else { return nil }
        return Double(s)
    }

    private func parseTime(year: String?, month: String?, day: String?,
                           hour: String?, minute: String?) -> Date? {
        guard let y = year, let m = month, let d = day,
              let h = hour, let mm = minute,
              let yi = Int(y), let mi = Int(m), let di = Int(d),
              let hi = Int(h), let mmi = Int(mm) else { return nil }
        var comps = DateComponents()
        comps.year = yi
        comps.month = mi
        comps.day = di
        comps.hour = hi
        comps.minute = mmi
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        return cal.date(from: comps)
    }
}

private extension Array where Element == String {
    func safe(_ i: Int) -> String? { indices.contains(i) ? self[i] : nil }
}
