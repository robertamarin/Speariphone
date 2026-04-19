//
//  SurgeModel.swift
//  Speariphone
//
//  Physics-based bottom surge model for dive visibility prediction.
//  Ported 1:1 from src/utils/surge.js so the iOS client scores the same
//  number as the web client for the same inputs.
//
//  Linear wave theory (deep-water approximation):
//      L = 1.56 * T^2                         wavelength, meters
//      k = 2*pi / L                           wavenumber
//      u = (pi * Hs / T) * exp(-k * d)        max horizontal orbital
//                                             velocity at depth d
//
//  When the orbital velocity at the diver's depth exceeds the sediment
//  lift threshold for the site's bottom type, particles suspend and
//  visibility collapses exponentially.
//

import Foundation

enum SurgeModel {

    /// Sediment lift thresholds in m/s calibrated against SoCal diver
    /// reports and the Scripps PIERVIZ underwater camera.
    static let sedimentThreshold: [BottomType: Double] = [
        .sand: 0.06,
        .rock: 0.15,
        .reef: 0.12,
        .kelp: 0.10,
        .pier: 0.06,
    ]

    struct Result: Equatable {
        /// Damped orbital velocity at the diver's depth, in m/s.
        let orbitalVelMps: Double
        /// Effective threshold for the site's structure mix, in m/s.
        let threshold: Double
        /// How far over threshold the velocity is (never negative).
        let excess: Double
        /// 1.0 = no surge impact, 0.0 = completely destroyed.
        let reductionFactor: Double
    }

    /// Max horizontal orbital velocity at depth `d` (meters).
    static func orbitalVelocity(hs: Double, tp: Double, depth d: Double) -> Double {
        guard hs > 0, tp > 0, d > 0 else { return 0 }
        let L = 1.56 * tp * tp
        let k = (2.0 * .pi) / L
        return (.pi * hs / tp) * exp(-k * d)
    }

    /// Mean sediment threshold across the site's bottom mix. Falls back
    /// to sand if no recognized structure is listed.
    static func effectiveThreshold(structures: [BottomType]) -> Double {
        guard !structures.isEmpty else { return sedimentThreshold[.sand]! }
        var sum = 0.0
        var n = 0
        for s in structures {
            if let t = sedimentThreshold[s] { sum += t; n += 1 }
        }
        return n > 0 ? sum / Double(n) : sedimentThreshold[.sand]!
    }

    /// Dense kelp damps wave energy about 30%.
    static func kelpDamping(structures: [BottomType]) -> Double {
        structures.contains(.kelp) ? 0.70 : 1.0
    }

    /// Compute surge-driven visibility reduction factor.
    ///
    ///     excess 0.00 -> factor 1.00 (crystal)
    ///     excess 0.05 -> factor 0.65
    ///     excess 0.10 -> factor 0.42
    ///     excess 0.20 -> factor 0.18
    ///     excess 0.40 -> factor 0.03
    ///     excess 0.60 -> factor 0.005 (destroyed)
    ///
    /// Uses `f = exp(-8 * excess)` which matches the React app's
    /// non-linear sediment suspension curve.
    static func reduction(hs: Double, tp: Double, depthM: Double, structures: [BottomType]) -> Result {
        let damping = kelpDamping(structures: structures)
        let u = orbitalVelocity(hs: hs, tp: tp, depth: depthM) * damping
        let th = effectiveThreshold(structures: structures)
        let excess = max(0, u - th)
        let raw = exp(-8.0 * excess)
        let clamped = min(1.0, max(0.02, raw))
        return Result(orbitalVelMps: u, threshold: th, excess: excess, reductionFactor: clamped)
    }
}
