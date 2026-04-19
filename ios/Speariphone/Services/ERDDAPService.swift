//
//  ERDDAPService.swift
//  Speariphone
//
//  NOAA ERDDAP oceanography grids:
//    - Sea surface temperature (OISST v2 high-res)
//    - Chlorophyll (NASA VIIRS, monthly)
//    - Upwelling index (NOAA PFEL coastwatch)
//
//  All pulled as a single-point CSV slice at the site's ERDDAP coord.
//

import Foundation

struct ERDDAPSample: Hashable {
    let observedAt: Date?
    let value: Double
}

actor ERDDAPService {

    /// Sea surface temperature in °C for a lat/lng.
    /// Uses NOAA OISST v2 high-res daily mean.
    func sst(lat: Double, lng: Double) async -> ERDDAPSample? {
        let now = Date()
        // OISST often lags by a day or two. Request the most recent
        // available slice by using "last" on the time axis.
        let urlString = """
        https://coastwatch.pfeg.noaa.gov/erddap/griddap/ncdcOisst21Agg_LonPM180.csv?sst\
        [(last)][(0.0):1:(0.0)][(\(lat)):1:(\(lat))][(\(lng)):1:(\(lng))]
        """
        guard let url = URL(string: urlString) else { return nil }
        guard let text = try? await HTTP.getText(url: url) else { return nil }
        _ = now
        return parseGridSample(text, valueColumn: 4)
    }

    /// Chlorophyll (mg/m^3) from NASA VIIRS monthly.
    func chlorophyll(lat: Double, lng: Double) async -> ERDDAPSample? {
        let urlString = """
        https://coastwatch.pfeg.noaa.gov/erddap/griddap/erdVHNchlamday.csv?chla\
        [(last)][(0.0):1:(0.0)][(\(lat)):1:(\(lat))][(\(lng)):1:(\(lng))]
        """
        guard let url = URL(string: urlString) else { return nil }
        guard let text = try? await HTTP.getText(url: url) else { return nil }
        return parseGridSample(text, valueColumn: 4)
    }

    /// PFEL upwelling index (m^3/s per 100m coast), most recent slice.
    func upwellingIndex(dataset: String) async -> ERDDAPSample? {
        let urlString = """
        https://coastwatch.pfeg.noaa.gov/erddap/griddap/\(dataset).csv?upwelling_index[(last)][(36):1:(36)]
        """
        guard let url = URL(string: urlString) else { return nil }
        guard let text = try? await HTTP.getText(url: url) else { return nil }
        return parseGridSample(text, valueColumn: 2)
    }

    // MARK: Parsing

    /// Parses an ERDDAP CSV response. First line is header, second is
    /// units, third is the single sample row.
    private func parseGridSample(_ csv: String, valueColumn: Int) -> ERDDAPSample? {
        let lines = csv.split(whereSeparator: { $0 == "\n" || $0 == "\r" })
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        guard lines.count >= 3 else { return nil }
        let fields = lines[2].split(separator: ",").map { String($0) }
        guard valueColumn < fields.count else { return nil }
        let s = fields[valueColumn]
        guard !s.isEmpty, s != "NaN", let v = Double(s) else { return nil }

        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let iso2 = ISO8601DateFormatter()
        iso2.formatOptions = [.withInternetDateTime]
        let date = iso.date(from: fields[0]) ?? iso2.date(from: fields[0])

        return ERDDAPSample(observedAt: date, value: v)
    }
}
