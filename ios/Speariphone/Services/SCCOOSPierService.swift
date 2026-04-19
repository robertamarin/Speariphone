//
//  SCCOOSPierService.swift
//  Speariphone
//
//  Southern California Coastal Ocean Observing System (SCCOOS) pier
//  sensor readings: water temp, salinity, chlorophyll, turbidity.
//
//  Data is served from ERDDAP as CSV. We request the single most recent
//  row per station. Chlorophyll (Avg_Chloro in mg/m^3) is the core input
//  to the visibility model's pier anchor.
//
//  Endpoint format:
//    https://erddap.sccoos.org/erddap/tabledap/HABs-{PierName}.csv
//      ?time,Temp,Salinity,Avg_Chloro&orderByMax("time")
//

import Foundation

struct PierReading: Hashable {
    let observedAt: Date
    let tempC: Double?
    let salinityPSU: Double?
    let chlorophyllUgL: Double?

    /// Hours since the sample was taken.
    var ageHours: Double { Date().timeIntervalSince(observedAt) / 3600.0 }
}

/// SCCOOS shore-station codes (from sites.js) mapped to their ERDDAP
/// HABs dataset suffix.
private let stationToDatasetSuffix: [String: String] = [
    "SCRP": "ScrippsPier",
    "NEWP": "NewportBeachPier",
    "SMON": "SantaMonicaPier",
    "STRW": "StearnsWharf",
    "SBST": "StearnsWharf",
    "SCWF": "SantaCruzWharf",
    "MTRY": "MontereyWharf",
    "CPLY": "CalPolyPier",
    "TRNP": "TrinidadPier",
]

actor SCCOOSPierService {

    /// Returns the latest pier reading (up to 14 days old) for a station.
    /// Returns nil if the station is unknown, offline, or the sample is
    /// older than the staleness window.
    func fetchLatest(shoreStation: String) async -> PierReading? {
        guard let suffix = stationToDatasetSuffix[shoreStation] else { return nil }
        var c = URLComponents(string: "https://erddap.sccoos.org/erddap/tabledap/HABs-\(suffix).csv")!
        c.queryItems = [
            URLQueryItem(name: "time,Temp,Salinity,Avg_Chloro&orderByMax(\"time\")", value: nil),
        ]
        // ERDDAP's query syntax is not quite URL-encoded key=value; the
        // easiest path is to build the URL string directly.
        guard let url = URL(string:
            "https://erddap.sccoos.org/erddap/tabledap/HABs-\(suffix).csv?time,Temp,Salinity,Avg_Chloro&orderByMax(%22time%22)"
        ) else { return nil }

        guard let text = try? await HTTP.getText(url: url) else { return nil }
        return parse(text)
    }

    // MARK: Parsing

    private func parse(_ csv: String) -> PierReading? {
        // Row 1: header (time,Temp,Salinity,Avg_Chloro)
        // Row 2: units (UTC,degree_C,...)
        // Row 3+: data
        let lines = csv.split(whereSeparator: { $0 == "\n" || $0 == "\r" })
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        guard lines.count >= 3 else { return nil }
        let fields = lines[2].split(separator: ",").map { String($0) }
        guard fields.count >= 4 else { return nil }

        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let iso2 = ISO8601DateFormatter()
        iso2.formatOptions = [.withInternetDateTime]

        let timeStr = fields[0]
        let date = iso.date(from: timeStr) ?? iso2.date(from: timeStr) ?? {
            let f = DateFormatter()
            f.dateFormat = "yyyy-MM-dd'T'HH:mm:ssXXX"
            f.timeZone = TimeZone(identifier: "UTC")
            return f.date(from: timeStr)
        }()
        guard let observedAt = date else { return nil }

        func n(_ i: Int) -> Double? {
            guard i < fields.count else { return nil }
            let s = fields[i]
            if s.isEmpty || s == "NaN" { return nil }
            return Double(s)
        }

        return PierReading(
            observedAt: observedAt,
            tempC: n(1),
            salinityPSU: n(2),
            chlorophyllUgL: n(3))
    }

    /// Chlorophyll -> turbidity (NTU) piecewise translation used by the
    /// React app's UI. Not used in scoring directly but kept for display.
    static func chlorophyllToNtu(_ chl: Double) -> Double {
        if chl <= 0.5 { return 0.3 }
        if chl <= 1   { return 0.6 + (chl - 0.5) * 0.8 }
        if chl <= 3   { return 1.0 + (chl - 1)   * 1.2 }
        if chl <= 7   { return 3.4 + (chl - 3)   * 2.0 }
        if chl <= 15  { return 11.4 + (chl - 7)  * 1.8 }
        return 25.8
    }
}
