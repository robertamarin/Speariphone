//
//  VisibilityModel.swift
//  Speariphone
//
//  Physics + pier-anchored visibility prediction. Ported from
//  src/utils/scoring.js (predictVisibility, predictFishProbability,
//  opportunityScore) so the iOS client mirrors the web client's output.
//
//  Key idea: start from a structure-based baseline, apply the physics
//  bottom surge reduction, then apply multiplicative penalties for
//  onshore wind / runoff / chlorophyll / upwelling / tide, then blend
//  with the shore-station pier anchor (PIERVIZ ground truth) whose
//  weight decays exponentially with distance. A hard ceiling relative
//  to the pier caps runaway visibility for nearby sites since they
//  share the same water mass.
//

import Foundation

// MARK: - Pier anchor stations

/// SCCOOS pier stations used as visibility ground-truth anchors. Lat/lng
/// and baseline "clear day" vis (feet) match the React app.
private struct PierStation {
    let lat: Double
    let lng: Double
    let name: String
    let baselineFt: Double
}

private let pierStations: [String: PierStation] = [
    "SCRP": .init(lat: 32.8669, lng: -117.2546, name: "Scripps", baselineFt: 14),
    "NEWP": .init(lat: 33.6061, lng: -117.9311, name: "Newport", baselineFt: 13),
    "SMON": .init(lat: 34.0083, lng: -118.4989, name: "Santa Monica", baselineFt: 12),
    "STRW": .init(lat: 34.4102, lng: -119.6856, name: "Stearns", baselineFt: 14),
    "SBST": .init(lat: 34.4102, lng: -119.6856, name: "Stearns", baselineFt: 14),
    "SCWF": .init(lat: 36.9614, lng: -122.0175, name: "Santa Cruz", baselineFt: 20),
    "MTRY": .init(lat: 36.6053, lng: -121.8917, name: "Monterey", baselineFt: 22),
    "CPLY": .init(lat: 35.1695, lng: -120.7425, name: "Cal Poly", baselineFt: 18),
    "TRNP": .init(lat: 41.0553, lng: -124.1478, name: "Trinidad", baselineFt: 25),
]

// MARK: - Inputs

struct VisibilityInputs {
    let site: DiveSite
    /// Significant wave height in meters.
    let waveHeightM: Double?
    /// Peak period in seconds.
    let swellPeriodS: Double?
    /// Swell direction in degrees (meteorological, from).
    let swellDirectionDeg: Double?
    /// Wind speed in knots.
    let windSpeedKts: Double?
    let windDirectionDeg: Double?
    /// Tide height in ft (current).
    let tideHeightFt: Double?
    let tideTrend: TideTrend
    /// Satellite chlorophyll mg/m^3.
    let chlorophyllUgL: Double?
    /// Rainfall sum over last 72 hours, inches.
    let rainfall72hIn: Double?
    /// PFEL upwelling index (m^3/s/100m).
    let upwellingIndex: Double?
    /// Optional SCCOOS pier chlorophyll sample (mg/m^3) + age.
    let pierChlorophyllUgL: Double?
    let pierAgeHours: Double?
}

enum TideTrend: String { case incoming, outgoing, unknown }

// MARK: - Output

struct VisibilityResult {
    /// 0-10 continuous score.
    let score: Double
    /// Estimated visibility in feet (1-40 clamped).
    let feetEst: Double
    /// Which source drove the estimate.
    let source: DataSource
    let confidence: DataConfidence
    /// Short detail string for the "why this number" UI.
    let detail: String
}

// MARK: - Visibility prediction

enum VisibilityModel {

    static func predict(_ i: VisibilityInputs) -> VisibilityResult {
        let site = i.site

        // --- Baseline visibility from bottom type mix ---
        var feet = site.baselineVisibilityFt

        // --- Exposure coefficient: how much swell energy hits us ---
        let exposure = exposureCoefficient(swellDirDeg: i.swellDirectionDeg,
                                           orientation: site.orientation,
                                           exposedDirs: site.exposedSwellDirs)

        // --- Physics: bottom surge ---
        let effectiveHs = (i.waveHeightM ?? 0) * exposure
        let surge = SurgeModel.reduction(
            hs: effectiveHs,
            tp: i.swellPeriodS ?? 10,
            depthM: site.typicalDiveDepthM,
            structures: site.structure)
        feet *= surge.reductionFactor

        // --- Wind effects ---
        let windOn = onshoreWindFactor(windDirDeg: i.windDirectionDeg,
                                       speedKts: i.windSpeedKts,
                                       orientation: site.orientation)
        let windOff = offshoreWindBonus(windDirDeg: i.windDirectionDeg,
                                        speedKts: i.windSpeedKts,
                                        orientation: site.orientation)
        feet *= (1 - windOn * 0.30)
        feet *= (1 + windOff * 0.10)

        // --- Rainfall runoff ---
        let runoff = runoffFactor(rainfall72hIn: i.rainfall72hIn,
                                  nearRiverMouth: site.nearRiverMouth)
        feet *= (1 - min(runoff * 0.45, 0.6))

        // --- Chlorophyll (pier with age weighting, else satellite) ---
        var pierUsed = false
        var pierAgeWeight = 0.0
        if let pierChl = i.pierChlorophyllUgL,
           let ageHrs = i.pierAgeHours, ageHrs < 336 {
            pierUsed = true
            let ageDays = ageHrs / 24.0
            pierAgeWeight = ageDays <= 3 ? 1.0 : max(0.3, 1.0 - (ageDays - 3) / 15.7)
            let pierMult = pierChlMultiplier(pierChl)
            let satMult = i.chlorophyllUgL.map(satChlMultiplier) ?? pierMult
            feet *= pierMult * pierAgeWeight + satMult * (1 - pierAgeWeight)
        } else if let chl = i.chlorophyllUgL {
            feet *= satChlMultiplier(chl)
        }

        // --- Upwelling ---
        if let ui = i.upwellingIndex, ui > 200 {
            feet *= 0.88
        }

        // --- Tide trend ---
        switch i.tideTrend {
        case .incoming: feet *= 1.08
        case .outgoing: feet *= 0.92
        case .unknown:  break
        }

        // --- Pier ground-truth anchor ---
        var pierAnchored = false
        var pierAnchorFt: Double? = nil
        var pierAnchorWeight = 0.0
        var pierAnchorName: String? = nil
        if let shore = site.shoreStation, let stn = pierStations[shore] {
            let distKm = haversineKm(site.latitude, site.longitude, stn.lat, stn.lng)
            // What the pier itself is seeing right now
            let chlForAnchor: Double? = pierUsed ? i.pierChlorophyllUgL : i.chlorophyllUgL
            pierAnchorFt = chlForAnchor.map { stn.baselineFt * pierChlMultiplier($0) }
                         ?? (stn.baselineFt * 0.80)
            pierAnchorName = stn.name

            pierAnchorWeight = 0.90 * exp(-distKm / 14.0)
            if pierAnchorWeight > 0.05, let anchor = pierAnchorFt {
                pierAnchored = true
                feet = feet * (1 - pierAnchorWeight) + anchor * pierAnchorWeight
            }

            // Visibility ceiling relative to pier
            if let anchor = pierAnchorFt, distKm < 45 {
                let structBonus = structureClarityBonus(site.structure)
                let maxBonus = structBonus * min(1.0, exp(-distKm / 22.0))
                let ceiling = anchor + maxBonus
                if feet > ceiling { feet = ceiling }
            }
        }

        feet = max(1.0, min(40.0, feet))

        // --- Confidence ---
        let hasBuoy = i.waveHeightM != nil && i.swellPeriodS != nil
        let hasFreshPier = pierUsed && pierAgeWeight >= 0.7
        let confidence: DataConfidence = {
            if hasBuoy && hasFreshPier && pierAnchored { return .high }
            if hasBuoy && (hasFreshPier || pierAnchored) { return .medium }
            if hasBuoy { return .medium }
            return .low
        }()

        // --- Detail string for the UI ---
        var detail = ""
        let waveFt = (i.waveHeightM ?? 0) * 3.281
        if hasBuoy {
            detail = String(format: "%.1fft @ %.0fs", waveFt, i.swellPeriodS ?? 0)
            detail += String(format: " · surge %.2f m/s at %.0fm",
                             surge.orbitalVelMps, site.typicalDiveDepthM)
            if surge.excess > 0 {
                detail += String(format: " (%.2f over threshold)", surge.excess)
            }
        } else {
            detail = "No buoy data available"
        }
        if pierUsed, let pierChl = i.pierChlorophyllUgL, let hrs = i.pierAgeHours {
            let ageLabel = hrs < 72
                ? "\(Int(hrs.rounded()))h ago"
                : "\(Int((hrs / 24).rounded()))d ago"
            let chlStr = String(format: "%.1f", pierChl)
            let wtStr = String(format: "%.2f", pierAgeWeight)
            detail += " · pier chl \(chlStr) mg/m³ (\(ageLabel), wt \(wtStr))"
        }
        if pierAnchored, let anchor = pierAnchorFt, let name = pierAnchorName {
            let ftStr = String(format: "%.0f", anchor)
            let wtStr = String(format: "%.2f", pierAnchorWeight)
            detail += " · \(name) anchor \(ftStr)ft (wt \(wtStr))"
        }

        let source: DataSource = pierAnchored ? .scrippsAnchor
            : pierUsed ? .sccoosPier
            : hasBuoy ? .ndbcBuoy
            : .inferred

        return VisibilityResult(
            score: ftToScore(feet),
            feetEst: feet,
            source: source,
            confidence: confidence,
            detail: detail)
    }

    // MARK: Helpers

    /// Exposure coefficient (0-1) based on how much of the swell hits the
    /// site. Siting a dive relative to swell direction matters more than
    /// wave height itself.
    private static func exposureCoefficient(swellDirDeg: Double?,
                                            orientation: Compass,
                                            exposedDirs: [Compass]) -> Double {
        guard let swellDeg = swellDirDeg else { return 0.5 }
        let siteDeg = orientation.degrees
        let minDiff = exposedDirs.map { angleDiff($0.degrees, swellDeg) }.min() ?? 180
        if minDiff < 45 {
            let directness = 1 - angleDiff(siteDeg, swellDeg) / 180
            return 0.55 + directness * 0.45
        }
        if minDiff < 75 { return 0.35 }
        if minDiff < 105 { return 0.15 }
        return 0.05
    }

    private static func onshoreWindFactor(windDirDeg: Double?,
                                          speedKts: Double?,
                                          orientation: Compass) -> Double {
        guard let windDeg = windDirDeg, let kts = speedKts, kts >= 3 else { return 0 }
        let siteDeg = orientation.degrees
        let onshoreAngle = angleDiff(windDeg, siteDeg)
        let onshoreRatio = max(0, 1 - onshoreAngle / 90)
        let speedFactor = min(kts / 25.0, 1.0)
        return onshoreRatio * speedFactor
    }

    private static func offshoreWindBonus(windDirDeg: Double?,
                                          speedKts: Double?,
                                          orientation: Compass) -> Double {
        guard let windDeg = windDirDeg, let kts = speedKts, kts >= 3 else { return 0 }
        let offshoreDeg = (orientation.degrees + 180).truncatingRemainder(dividingBy: 360)
        let offshoreAngle = angleDiff(windDeg, offshoreDeg)
        if offshoreAngle > 60 { return 0 }
        let offshoreRatio = 1 - offshoreAngle / 60
        let speedFactor: Double = kts < 12
            ? min(kts / 8.0, 1.0)
            : max(0, 1 - (kts - 12) / 15)
        return offshoreRatio * speedFactor
    }

    private static func runoffFactor(rainfall72hIn: Double?, nearRiverMouth: Bool) -> Double {
        guard let r = rainfall72hIn, r > 0 else { return 0 }
        let base = min(r / 2.0, 1.0)
        return nearRiverMouth ? base * 1.5 : base
    }

    private static func pierChlMultiplier(_ chl: Double) -> Double {
        if chl > 12 { return 0.22 }
        if chl > 7  { return 0.35 }
        if chl > 4  { return 0.50 }
        if chl > 2  { return 0.65 }
        if chl > 1  { return 0.80 }
        if chl > 0.5 { return 0.92 }
        return 1.00
    }

    private static func satChlMultiplier(_ chl: Double) -> Double {
        if chl > 10 { return 0.40 }
        if chl > 5  { return 0.58 }
        if chl > 2  { return 0.75 }
        if chl > 1  { return 0.88 }
        return 1.00
    }

    private static func structureClarityBonus(_ structures: [BottomType]) -> Double {
        guard !structures.isEmpty else { return 2 }
        var best = 0.0
        for s in structures {
            switch s {
            case .kelp: best = max(best, 6)
            case .reef: best = max(best, 5)
            case .rock: best = max(best, 4)
            case .pier: best = max(best, 0)
            case .sand: best = max(best, 2)
            }
        }
        return best
    }

    private static func angleDiff(_ a: Double, _ b: Double) -> Double {
        let d = abs(a - b)
        return d > 180 ? 360 - d : d
    }

    private static func haversineKm(_ lat1: Double, _ lng1: Double,
                                    _ lat2: Double, _ lng2: Double) -> Double {
        let r = 6371.0
        let toRad = { (d: Double) in d * .pi / 180 }
        let dLat = toRad(lat2 - lat1)
        let dLng = toRad(lng2 - lng1)
        let a = sin(dLat / 2) * sin(dLat / 2)
            + cos(toRad(lat1)) * cos(toRad(lat2)) * sin(dLng / 2) * sin(dLng / 2)
        return 2 * r * asin(sqrt(a))
    }

    /// Piecewise-linear feet -> 0-10 score.
    static func ftToScore(_ ft: Double) -> Double {
        let pts: [(Double, Double)] = [
            (0, 0.5), (2, 1.5), (3, 2.2), (5, 3.2), (7, 4.2),
            (10, 5.3), (15, 6.5), (20, 7.2), (25, 8.0), (30, 8.7),
            (40, 9.5), (50, 10.0),
        ]
        if ft <= pts.first!.0 { return pts.first!.1 }
        if ft >= pts.last!.0 { return pts.last!.1 }
        for i in 0..<(pts.count - 1) {
            let (x0, y0) = pts[i]
            let (x1, y1) = pts[i + 1]
            if ft >= x0 && ft <= x1 {
                let t = (ft - x0) / (x1 - x0)
                return (y0 + t * (y1 - y0) * 10).rounded() / 10
            }
        }
        return 5.0
    }
}

// MARK: - Fish probability model

struct FishInputs {
    let speciesId: String
    let waterTempC: Double?
    let month: Int
    let upwellingIndex: Double?
    /// 0-1 (0=new, 0.5=full)
    let moonPhase: Double?
    let chlorophyllUgL: Double?
    let tideTrend: TideTrend
    let visibilityScore: Double?
}

enum FishModel {

    /// 0-10 probability a targetable fish is around.
    static func predict(_ i: FishInputs) -> Double {
        let species = Species.all.first { $0.id == i.speciesId } ?? Species.all[0]
        var score = 5.0

        // Seasonal
        if let peak = species.peakMonths {
            if peak.contains(i.month) { score += 2.0 }
            else {
                let adjacent = peak.contains { m in
                    abs(m - i.month) <= 1 || abs(m - i.month) >= 11
                }
                score += adjacent ? 0.5 : -1.5
            }
        } else if [6, 7, 8, 9, 10].contains(i.month) {
            score += 1.0
        }

        // Temperature
        if let range = species.tempRangeC, let t = i.waterTempC {
            if range.contains(t) { score += 2.0 }
            else if (range.lowerBound - 2 ... range.upperBound + 2).contains(t) { score += 0.5 }
            else { score -= 2.0 }
        }

        // Upwelling
        if let ui = i.upwellingIndex {
            if ui > 150 { score += 1.0 }
            else if ui > 50 { score += 0.5 }
            else if ui < -50 { score -= 0.5 }
        }

        // Moon
        if let mp = i.moonPhase {
            let nearNewOrFull = mp < 0.1 || mp > 0.9 || (mp > 0.4 && mp < 0.6)
            if nearNewOrFull { score += 0.8 }
        }

        // Chlorophyll (plankton bait)
        if let chl = i.chlorophyllUgL {
            if chl > 3 && chl < 15 { score += 0.5 }
            else if chl >= 15 { score -= 0.5 }
        }

        // Tide
        if i.tideTrend == .incoming { score += 0.5 }

        // Poor vis punishes findability
        if let vis = i.visibilityScore, vis < 3 { score -= 1.0 }

        return max(0, min(10, (score * 10).rounded() / 10))
    }
}

/// 60/40 weighted opportunity score. Caps at 3 when vis is terrible.
func opportunityScore(visScore10: Double, fishScore10: Double) -> Double {
    var s = visScore10 * 0.6 + fishScore10 * 0.4
    if visScore10 < 3 { s = min(s, 3) }
    return max(0, min(10, (s * 10).rounded() / 10))
}

// MARK: - Moon phase

enum MoonPhase {
    /// 0-1 (0 = new, 0.5 = full).
    static func phase(at date: Date = Date()) -> Double {
        let synodic = 29.53058867
        // 2000-01-06T18:14Z - known new moon
        let knownNew = Date(timeIntervalSince1970: 947182440)
        let diffDays = date.timeIntervalSince(knownNew) / 86400.0
        let raw = diffDays.truncatingRemainder(dividingBy: synodic)
        return ((raw + synodic).truncatingRemainder(dividingBy: synodic)) / synodic
    }

    static func label(_ phase: Double) -> (name: String, icon: String) {
        if phase < 0.0625 || phase >= 0.9375 { return ("New Moon", "🌑") }
        if phase < 0.1875 { return ("Waxing Crescent", "🌒") }
        if phase < 0.3125 { return ("First Quarter", "🌓") }
        if phase < 0.4375 { return ("Waxing Gibbous", "🌔") }
        if phase < 0.5625 { return ("Full Moon", "🌕") }
        if phase < 0.6875 { return ("Waning Gibbous", "🌖") }
        if phase < 0.8125 { return ("Last Quarter", "🌗") }
        return ("Waning Crescent", "🌘")
    }
}
