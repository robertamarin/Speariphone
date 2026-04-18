//
//  FishProbabilityEngine.swift
//  Speariphone
//
//  Deterministic heuristic engine producing:
//   - estimated underwater visibility (ft)
//   - overall dive-quality score
//   - species-agnostic "fish probability" for the site
//
//  The model is intentionally simple and explainable so a diver can
//  sanity-check it against their own experience.
//

import Foundation

struct FishProbabilityEngine {

    /// Estimate visibility from swell, period, and recent rain.
    func estimateVisibility(site: DiveSite,
                            swellFt: Double,
                            periodS: Double,
                            precipIn: Double) -> Int {
        let baseline = Double(site.averageVisibilityFt)

        // Heavier swell stirs up the column.
        let swellPenalty = max(0, swellFt - 2.0) * 3.2

        // Short, choppy periods hurt clarity more than long clean groundswell.
        let periodBonus: Double = {
            if periodS >= 14 { return 4 }
            if periodS >= 11 { return 1.5 }
            if periodS >= 8  { return 0 }
            return -3
        }()

        // Recent rainfall muddies runoff — bigger hit to north/central coast.
        let rainFactor: Double = {
            switch site.region {
            case .northCoast, .sanFrancisco, .centralCoast, .bigSur: return 28
            default: return 14
            }
        }()
        let rainPenalty = min(baseline * 0.75, precipIn * rainFactor)

        let raw = baseline - swellPenalty + periodBonus - rainPenalty
        return max(1, min(80, Int(raw.rounded())))
    }

    /// Overall "should I dive today" score, 0-1.
    func divingScore(site: DiveSite,
                     swellFt: Double,
                     waveFt: Double,
                     windMph: Double,
                     precipIn: Double,
                     visibilityFt: Int) -> Double {
        // Visibility weight: higher is better, normalized against site baseline.
        let visRatio = Double(visibilityFt) / max(1, Double(site.averageVisibilityFt))
        let visComponent = clamp(visRatio, 0, 1.4) / 1.4

        // Swell: ideal around 2-3ft, punitive above 6ft.
        let swellComponent: Double = {
            if swellFt <= 3 { return 1.0 }
            if swellFt <= 5 { return 0.7 }
            if swellFt <= 7 { return 0.4 }
            if swellFt <= 9 { return 0.2 }
            return 0.05
        }()

        // Wind: glass is king.
        let windComponent: Double = {
            if windMph <= 6  { return 1.0 }
            if windMph <= 12 { return 0.7 }
            if windMph <= 18 { return 0.4 }
            if windMph <= 25 { return 0.2 }
            return 0.05
        }()

        // Rain punishes near-shore dives more.
        let rainComponent: Double = max(0, 1.0 - precipIn * 2.5)

        // Wave height sanity check (combined sea state).
        let waveComponent: Double = {
            if waveFt <= 3  { return 1.0 }
            if waveFt <= 5  { return 0.7 }
            if waveFt <= 7  { return 0.4 }
            return 0.15
        }()

        // Weighted blend.
        let score = 0.30 * visComponent
                  + 0.25 * swellComponent
                  + 0.20 * windComponent
                  + 0.15 * waveComponent
                  + 0.10 * rainComponent
        return clamp(score, 0, 1)
    }

    /// Probability that *something shootable is around*, blending:
    ///  - site baseline quality
    ///  - water temperature preference (species specific to region)
    ///  - visibility
    ///  - time of day (dawn/dusk bias)
    ///  - seasonality
    func fishProbability(site: DiveSite,
                         time: Date,
                         waterTempF: Double,
                         visibilityFt: Int,
                         swellFt: Double,
                         windMph: Double) -> Double {
        // Regional temp preference window (degF).
        let (tMin, tMax, tPeak): (Double, Double, Double) = {
            switch site.region {
            case .northCoast, .sanFrancisco:
                return (48, 60, 54)
            case .centralCoast, .bigSur:
                return (50, 62, 57)
            case .southCentral, .losAngeles:
                return (56, 70, 64)
            case .orangeCounty, .sanDiego, .channelIslands:
                return (58, 72, 66)
            }
        }()
        let tempComp: Double
        if waterTempF < tMin || waterTempF > tMax {
            tempComp = 0.2
        } else {
            let distance = abs(waterTempF - tPeak)
            let half = (tMax - tMin) / 2
            tempComp = clamp(1 - distance / half, 0.2, 1)
        }

        // Visibility component.
        let visRatio = Double(visibilityFt) / max(1, Double(site.averageVisibilityFt))
        let visComp = clamp(visRatio, 0.2, 1.3) / 1.3

        // Dawn / dusk bonus.
        let hour = Calendar.current.component(.hour, from: time)
        let todComp: Double = {
            switch hour {
            case 5, 6, 7, 17, 18, 19: return 1.0
            case 4, 8, 9, 16, 20:     return 0.8
            case 10, 11, 15:          return 0.65
            case 12, 13, 14:          return 0.55
            default:                  return 0.45
            }
        }()

        // Seasonality bonus from the site's preferred months.
        let month = Calendar.current.component(.month, from: time)
        let seasonComp: Double = site.bestSeason.map(\.rawValue).contains(month) ? 1.0 : 0.65

        // Sea state penalty — fish scatter in slop.
        let seaComp: Double = {
            let gnarly = swellFt >= 6 || windMph >= 18
            return gnarly ? 0.5 : 1.0
        }()

        let p = 0.30 * tempComp
              + 0.25 * visComp
              + 0.20 * todComp
              + 0.15 * seasonComp
              + 0.10 * seaComp
        return clamp(p, 0, 1)
    }

    private func clamp(_ v: Double, _ lo: Double, _ hi: Double) -> Double {
        min(max(v, lo), hi)
    }
}
