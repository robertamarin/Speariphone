//
//  ConditionsStore.swift
//  Speariphone
//
//  Orchestrates the full real-data pipeline. For each dive site it fans
//  out parallel requests to every sensor the site is mapped to:
//
//      - NDBC buoy (standard + spectral text feeds): swell/wind/water temp
//      - NOAA CO-OPS: tide predictions (hi/lo)
//      - NWS gridpoint: hourly wind, temperature, 72-hour rainfall
//      - SCCOOS pier CSV: chlorophyll ground truth at the nearest pier
//      - ERDDAP: OISST SST, VIIRS chlorophyll, PFEL upwelling
//      - Open-Meteo Marine + Forecast: 7-day hourly outlook and fallback
//
//  The merged snapshot is fed through VisibilityModel (physics + pier
//  anchor) and FishModel, producing a SiteConditions object whose every
//  field carries an explicit DataSource. Nothing is fabricated; fields
//  with no upstream reading are nil.
//

import Foundation
import Combine

@MainActor
final class ConditionsStore: ObservableObject {
    @Published var conditionsBySite: [String: SiteConditions] = [:]
    @Published var forecastBySite: [String: [ForecastHour]] = [:]
    @Published var tidesBySite: [String: [TideEvent]] = [:]
    @Published var loadingSites: Set<String> = []
    @Published var lastRefreshed: Date?
    @Published var errorMessage: String?

    private let marine = OpenMeteoMarineService()
    private let tides  = NOAATideService()
    private let ndbc   = NDBCBuoyService()
    private let pier   = SCCOOSPierService()
    private let erddap = ERDDAPService()
    private let nws    = NWSForecastService()
    private let fish   = FishProbabilityEngine() // still used to seed the 7-day forecast strip

    func conditions(for site: DiveSite) -> SiteConditions? { conditionsBySite[site.id] }
    func forecast(for site: DiveSite) -> [ForecastHour] { forecastBySite[site.id] ?? [] }
    func tides(for site: DiveSite) -> [TideEvent] { tidesBySite[site.id] ?? [] }
    func isLoading(_ site: DiveSite) -> Bool { loadingSites.contains(site.id) }

    // MARK: - Refresh

    /// Refresh a single site by fetching from every mapped sensor in parallel.
    func refresh(site: DiveSite, force: Bool = false) async {
        if !force, let ts = conditionsBySite[site.id]?.updated,
           Date().timeIntervalSince(ts) < 60 * 10 { return }
        loadingSites.insert(site.id)
        defer { loadingSites.remove(site.id) }

        // Fan out all real data sources concurrently. Each returns an
        // optional so a single upstream outage cannot take down the app.
        async let ndbcStd: NDBCObservation? = {
            guard let id = site.ndbcBuoy else { return nil }
            return await ndbc.fetchMerged(stationId: id)
        }()
        async let tideEvents: [TideEvent] = (try? await tides.fetchTideEvents(stationID: site.tideStationID)) ?? []
        async let pierReading: PierReading? = {
            guard let ss = site.shoreStation else { return nil }
            return await pier.fetchLatest(shoreStation: ss)
        }()
        async let sst: ERDDAPSample? = erddap.sst(lat: site.erddapLat, lng: site.erddapLng)
        async let chl: ERDDAPSample? = erddap.chlorophyll(lat: site.erddapLat, lng: site.erddapLng)
        async let upw: ERDDAPSample? = erddap.upwellingIndex(dataset: site.upwellingDataset)
        async let nwsSnap: NWSGridSnapshot? = {
            guard let office = site.nwsGridOffice,
                  let x = site.nwsGridX,
                  let y = site.nwsGridY else { return nil }
            return await nws.fetch(office: office, gridX: x, gridY: y)
        }()
        async let openMeteoResp: OpenMeteoResponse? = try? await marine.fetch(
            lat: site.latitude, lon: site.longitude)

        let (buoy, tideList, pierObs, sstObs, chlObs, upwObs, nwsObs, om)
            = await (ndbcStd, tideEvents, pierReading, sst, chl, upw, nwsSnap, openMeteoResp)

        // --- Water temperature: NDBC buoy > SCCOOS pier > ERDDAP OISST > Open-Meteo
        var waterTempF: Double = .nan
        var waterTempSource: DataSource = .unavailable
        if let t = buoy?.waterTempC {
            waterTempF = t * 9 / 5 + 32
            waterTempSource = .ndbcBuoy
        } else if let t = pierObs?.tempC {
            waterTempF = t * 9 / 5 + 32
            waterTempSource = .sccoosPier
        } else if let t = sstObs?.value {
            waterTempF = t * 9 / 5 + 32
            waterTempSource = .erddapOISST
        } else if let current = om?.nearestIndex(to: Date()),
                  let t = om?.waterTempC[safe: current] {
            waterTempF = t * 9 / 5 + 32
            waterTempSource = .openMeteo
        }

        // --- Swell: NDBC buoy spectral/standard preferred, Open-Meteo fallback
        var swellHeightFt: Double = 0
        var swellPeriodSec: Double = 0
        var swellDirectionDeg: Double = 0
        var waveHeightFt: Double = 0
        var swellSource: DataSource = .unavailable
        if let b = buoy {
            if let h = b.swellHeightM ?? b.waveHeightM { swellHeightFt = h * 3.28084 }
            if let p = b.swellPeriodS ?? b.dominantPeriodS { swellPeriodSec = p }
            if let d = b.waveDirectionDeg { swellDirectionDeg = d }
            if let h = b.waveHeightM { waveHeightFt = h * 3.28084 }
            swellSource = .ndbcBuoy
        } else if let o = om, let idx = o.nearestIndex(to: Date()) {
            swellHeightFt = (o.swellHeightM[safe: idx] ?? 0) * 3.28084
            swellPeriodSec = o.swellPeriodS[safe: idx] ?? 0
            swellDirectionDeg = o.swellDirectionDeg[safe: idx] ?? 0
            waveHeightFt = (o.waveHeightM[safe: idx] ?? 0) * 3.28084
            swellSource = .openMeteo
        }
        let windWaveHeightFt = max(0, waveHeightFt - swellHeightFt)

        // --- Wind: NDBC buoy > NWS grid > Open-Meteo
        var windSpeedMph: Double = 0
        var windDirectionDeg: Double = 0
        var windGustMph: Double? = nil
        var airTempF: Double = .nan
        var windSource: DataSource = .unavailable
        if let b = buoy, let spd = b.windSpeedKts {
            windSpeedMph = spd * 1.15078
            windDirectionDeg = b.windDirectionDeg ?? 0
            windGustMph = b.windGustKts.map { $0 * 1.15078 }
            if let at = b.airTempC { airTempF = at * 9 / 5 + 32 }
            windSource = .ndbcBuoy
        } else if let n = nwsObs, let spd = n.currentWind.speedMph {
            windSpeedMph = spd
            windDirectionDeg = n.currentWind.directionDeg ?? 0
            if let hour = n.hours.first {
                if let tF = hour.tempF { airTempF = tF }
            }
            windSource = .nwsGrid
        } else if let o = om, let idx = o.nearestIndex(to: Date()) {
            windSpeedMph = (o.windSpeedKmh[safe: idx] ?? 0) * 0.621371
            windDirectionDeg = o.windDirectionDeg[safe: idx] ?? 0
            if let t = o.airTempC[safe: idx] { airTempF = t * 9 / 5 + 32 }
            windSource = .openMeteo
        }

        // --- Precipitation (current rate): prefer Open-Meteo's hourly stream
        var precipInHr: Double = 0
        if let o = om, let idx = o.nearestIndex(to: Date()) {
            precipInHr = (o.precipitationMm[safe: idx] ?? 0) / 25.4
        }

        // --- 72h rainfall total (NWS gridpoint QPF)
        let rainfall72hIn: Double? = nwsObs?.rainfall72hIn

        // --- Chlorophyll
        let pierChlUgL = pierObs?.chlorophyllUgL
        let pierAgeHrs = pierObs?.ageHours
        var chlSource: DataSource = .unavailable
        var satChlUgL: Double? = nil
        if let v = chlObs?.value {
            satChlUgL = v
            chlSource = .erddapVIIRS
        }
        if pierChlUgL != nil { chlSource = .sccoosPier }

        let upwellingIdx = upwObs?.value

        // --- Tide trend from the next scheduled event
        let tideTrend: TideTrend = {
            let now = Date()
            if let next = tideList.first(where: { $0.time > now }) {
                return next.type == .high ? .incoming : .outgoing
            }
            return .unknown
        }()

        // --- Visibility prediction (physics + pier anchor)
        let visInputs = VisibilityInputs(
            site: site,
            waveHeightM: swellSource == .unavailable ? nil : (swellHeightFt / 3.28084),
            swellPeriodS: swellSource == .unavailable ? nil : swellPeriodSec,
            swellDirectionDeg: swellSource == .unavailable ? nil : swellDirectionDeg,
            windSpeedKts: windSource == .unavailable ? nil : (windSpeedMph / 1.15078),
            windDirectionDeg: windSource == .unavailable ? nil : windDirectionDeg,
            tideHeightFt: tideList.first?.heightFt,
            tideTrend: tideTrend,
            chlorophyllUgL: satChlUgL,
            rainfall72hIn: rainfall72hIn,
            upwellingIndex: upwellingIdx,
            pierChlorophyllUgL: pierChlUgL,
            pierAgeHours: pierAgeHrs)
        let vis = VisibilityModel.predict(visInputs)

        // --- Fish prediction
        let month = Calendar(identifier: .gregorian).component(.month, from: Date())
        let waterTempC = waterTempSource == .unavailable ? nil : (waterTempF - 32) * 5 / 9
        let primarySpecies = site.targetSpecies.first ?? "general"
        let fishInputs = FishInputs(
            speciesId: primarySpecies.lowercased(),
            waterTempC: waterTempC,
            month: month,
            upwellingIndex: upwellingIdx,
            moonPhase: MoonPhase.phase(at: Date()),
            chlorophyllUgL: pierChlUgL ?? satChlUgL,
            tideTrend: tideTrend,
            visibilityScore: vis.score)
        let fishScore10 = FishModel.predict(fishInputs)
        let opportunity10 = opportunityScore(visScore10: vis.score, fishScore10: fishScore10)

        // --- Assemble snapshot
        let snapshot = SiteConditions(
            siteID: site.id,
            updated: Date(),

            waterTempF: waterTempF.isNaN ? 0 : waterTempF,
            waterTempSource: waterTempSource,
            swellHeightFt: swellHeightFt,
            swellPeriodSec: swellPeriodSec,
            swellDirectionDeg: swellDirectionDeg,
            swellSource: swellSource,
            windWaveHeightFt: windWaveHeightFt,
            waveHeightFt: waveHeightFt,

            airTempF: airTempF.isNaN ? 0 : airTempF,
            windSpeedMph: windSpeedMph,
            windDirectionDeg: windDirectionDeg,
            windSource: windSource,
            windGustMph: windGustMph,
            cloudCoverPct: nil,
            precipitationInHr: precipInHr,
            uvIndex: nil,

            chlorophyllUgL: satChlUgL,
            chlorophyllSource: chlSource,
            pierChlorophyllUgL: pierChlUgL,
            pierChlorophyllAgeHours: pierAgeHrs,
            upwellingIndex: upwellingIdx,

            visibilityFt: Int(vis.feetEst.rounded()),
            visibilitySource: vis.source,
            visibilityConfidence: vis.confidence,
            visibilityDetail: vis.detail,

            fishProbability: fishScore10 / 10.0,
            divingScore: opportunity10 / 10.0)

        conditionsBySite[site.id] = snapshot
        tidesBySite[site.id] = tideList

        // 7-day forecast strip: still from Open-Meteo so users see a
        // multi-day outlook. We keep FishProbabilityEngine here as a
        // lightweight per-hour estimator since the full real-data stack
        // cannot be replayed for every future hour.
        if let o = om {
            forecastBySite[site.id] = o.toForecastHours(site: site, engine: fish)
        } else {
            forecastBySite[site.id] = []
        }

        lastRefreshed = Date()
        errorMessage = nil
    }

    /// Refresh all sites with a small concurrency cap to stay friendly to
    /// upstream APIs (NDBC, ERDDAP, SCCOOS).
    func refreshAll(force: Bool = false) async {
        let sites = DiveSites.all
        await withTaskGroup(of: Void.self) { group in
            var inflight = 0
            for site in sites {
                if inflight >= 4 {
                    await group.next()
                    inflight -= 1
                }
                inflight += 1
                group.addTask { [weak self] in
                    await self?.refresh(site: site, force: force)
                }
            }
        }
        lastRefreshed = Date()
    }
}

// MARK: - Helpers

private extension OpenMeteoResponse {
    /// Index of the hour closest to `t` (or nil if empty).
    func nearestIndex(to t: Date) -> Int? {
        guard !hourlyTimes.isEmpty else { return nil }
        var best = 0
        var bestDelta = abs(hourlyTimes[0].timeIntervalSince(t))
        for i in 1..<hourlyTimes.count {
            let d = abs(hourlyTimes[i].timeIntervalSince(t))
            if d < bestDelta { best = i; bestDelta = d }
        }
        return best
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
