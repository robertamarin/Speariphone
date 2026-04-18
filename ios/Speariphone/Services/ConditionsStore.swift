//
//  ConditionsStore.swift
//  Speariphone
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
    private let fish   = FishProbabilityEngine()

    func conditions(for site: DiveSite) -> SiteConditions? { conditionsBySite[site.id] }
    func forecast(for site: DiveSite) -> [ForecastHour] { forecastBySite[site.id] ?? [] }
    func tides(for site: DiveSite) -> [TideEvent] { tidesBySite[site.id] ?? [] }
    func isLoading(_ site: DiveSite) -> Bool { loadingSites.contains(site.id) }

    /// Refresh a single site.
    func refresh(site: DiveSite, force: Bool = false) async {
        if !force, let ts = conditionsBySite[site.id]?.updated,
           Date().timeIntervalSince(ts) < 60 * 10 { return }
        loadingSites.insert(site.id)
        defer { loadingSites.remove(site.id) }

        do {
            async let marineResp = marine.fetch(lat: site.latitude, lon: site.longitude)
            async let tideResp   = tides.fetchTideEvents(stationID: site.tideStationID)
            let (m, t) = try await (marineResp, tideResp)

            let hourly = m.toForecastHours(site: site, engine: fish)
            let current = hourly.nearestHour() ?? hourly.first ?? .placeholder(for: site)

            conditionsBySite[site.id] = current.toSiteConditions(site: site)
            forecastBySite[site.id] = hourly
            tidesBySite[site.id] = t
            lastRefreshed = Date()
            errorMessage = nil
        } catch {
            errorMessage = "Couldn't refresh \(site.shortName). \(error.localizedDescription)"
        }
    }

    /// Refresh all sites with a small concurrency cap.
    func refreshAll(force: Bool = false) async {
        let sites = DiveSites.all
        await withTaskGroup(of: Void.self) { group in
            var inflight = 0
            for site in sites {
                if inflight >= 6 {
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

extension Array where Element == ForecastHour {
    func nearestHour() -> ForecastHour? {
        let now = Date()
        return self.min(by: { abs($0.time.timeIntervalSince(now)) < abs($1.time.timeIntervalSince(now)) })
    }
}

extension ForecastHour {
    static func placeholder(for site: DiveSite) -> ForecastHour {
        ForecastHour(time: Date(),
                     waveHeightFt: 3, swellHeightFt: 2, swellPeriodSec: 10,
                     windSpeedMph: 6, windDirectionDeg: 270,
                     waterTempF: 58, airTempF: 65,
                     precipitationInHr: 0,
                     visibilityFt: site.averageVisibilityFt,
                     fishProbability: 0.5, divingScore: 0.5)
    }

    func toSiteConditions(site: DiveSite) -> SiteConditions {
        SiteConditions(
            siteID: site.id,
            updated: Date(),
            waterTempF: waterTempF,
            swellHeightFt: swellHeightFt,
            swellPeriodSec: swellPeriodSec,
            swellDirectionDeg: windDirectionDeg,
            windWaveHeightFt: max(0, waveHeightFt - swellHeightFt),
            waveHeightFt: waveHeightFt,
            airTempF: airTempF,
            windSpeedMph: windSpeedMph,
            windDirectionDeg: windDirectionDeg,
            windGustMph: windSpeedMph * 1.25,
            cloudCoverPct: 30,
            precipitationInHr: precipitationInHr,
            uvIndex: 5,
            visibilityFt: visibilityFt,
            fishProbability: fishProbability,
            divingScore: divingScore)
    }
}
