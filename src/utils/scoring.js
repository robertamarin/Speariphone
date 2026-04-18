// Dive conditions scoring algorithms
// Visibility prediction, fish probability, and spearfishing opportunity score

import { SPECIES } from '../data/sites'
import { computeSurgeReduction, typicalDiveDepth } from './surge'

// Direction compass mapping
const DIR_DEGREES = {
  N: 0, NNE: 22.5, NE: 45, ENE: 67.5,
  E: 90, ESE: 112.5, SE: 135, SSE: 157.5,
  S: 180, SSW: 202.5, SW: 225, WSW: 247.5,
  W: 270, WNW: 292.5, NW: 315, NNW: 337.5,
}

function dirToDeg(dir) {
  if (typeof dir === 'number') return dir
  return DIR_DEGREES[dir] ?? 0
}

// Compute angular difference between two directions
function angleDiff(a, b) {
  const diff = Math.abs(a - b)
  return diff > 180 ? 360 - diff : diff
}

// Calculate wave energy: E = Hs^2 * T
function waveEnergy(waveHeightM, periodS) {
  if (!waveHeightM || !periodS) return 0
  return waveHeightM * waveHeightM * periodS
}

// Exposure coefficient: how much of the swell hits this site
// site.orientation = direction the coast FACES (open water direction)
// swellDir = direction swell is coming FROM
// Best exposure when swell comes FROM the direction site faces (head-on).
function exposureCoefficient(swellDir, site) {
  if (!swellDir) return 0.5
  const swellDeg = dirToDeg(swellDir)
  const siteDeg = dirToDeg(site.orientation)

  // Nearest listed exposed direction determines base exposure
  const minDiff = Math.min(...site.exposedSwellDirs.map(d => angleDiff(dirToDeg(d), swellDeg)))

  if (minDiff < 45) {
    // Directness relative to site-facing: 0 = head-on, 90 = glancing
    const directness = 1 - angleDiff(siteDeg, swellDeg) / 180
    return 0.55 + directness * 0.45
  }
  if (minDiff < 75) return 0.35 // partial wrap
  if (minDiff < 105) return 0.15 // mostly sheltered
  return 0.05 // fully sheltered (blocked by land)
}

// Onshore wind factor (0 = offshore/calm, 1 = strong onshore)
// Onshore wind blows FROM water TOWARD land — i.e., wind comes FROM the
// direction the site faces. A W-facing site: wind FROM W = onshore (bad).
function onshoreWindFactor(windDir, windSpeedKts, siteOrientation) {
  if (!windSpeedKts || windSpeedKts < 3) return 0
  const siteDeg = dirToDeg(siteOrientation)
  const windDeg = dirToDeg(windDir)
  // Angular distance between wind-origin and site-facing: 0 = pure onshore
  const onshoreAngle = angleDiff(windDeg, siteDeg)
  const onshoreRatio = Math.max(0, 1 - onshoreAngle / 90)
  const speedFactor = Math.min(windSpeedKts / 25, 1)
  return onshoreRatio * speedFactor
}

// Offshore wind bonus (clean glassy surface when wind blows off the land)
function offshoreWindBonus(windDir, windSpeedKts, siteOrientation) {
  if (!windSpeedKts || windSpeedKts < 3) return 0
  const siteDeg = dirToDeg(siteOrientation)
  const windDeg = dirToDeg(windDir)
  const offshoreAngle = angleDiff(windDeg, (siteDeg + 180) % 360)
  if (offshoreAngle > 60) return 0
  const offshoreRatio = 1 - offshoreAngle / 60
  // Moderate offshore (5-12kt) is ideal; extreme gets choppy further out
  const speedFactor = windSpeedKts < 12 ? Math.min(windSpeedKts / 8, 1) : Math.max(0, 1 - (windSpeedKts - 12) / 15)
  return offshoreRatio * speedFactor
}

// Rainfall runoff factor
function runoffFactor(rainfall72h, nearRiverMouth) {
  if (!rainfall72h || rainfall72h <= 0) return 0
  const base = Math.min(rainfall72h / 2, 1) // 0-1 scale, caps at 2 inches
  return nearRiverMouth ? base * 1.5 : base
}

/**
 * Predict underwater visibility using physics-based bottom surge model.
 *
 * Core approach: Start with the site's baseline visibility (determined by
 * bottom type and typical conditions), then apply physics-based reductions:
 *
 *  1. SURGE (primary): Orbital velocity at dive depth from live buoy Hs + Tp.
 *     Uses linear wave theory: u = (pi*Hs/T) * exp(-2*pi*d/L).
 *     When u exceeds the sediment lift threshold for the site's bottom type,
 *     visibility drops exponentially.
 *
 *  2. WIND: Onshore wind churns the surface layer and pushes turbid water
 *     inshore. Offshore wind cleans it slightly.
 *
 *  3. RUNOFF: Recent rainfall drives turbid river plumes into nearshore.
 *     Amplified for sites near river mouths.
 *
 *  4. CHLOROPHYLL: Green water from plankton blooms. Only used as modifier
 *     if pier sample is fresh (< 72 hours old).
 *
 *  5. TIDE: Incoming tide generally brings cleaner offshore water.
 *
 *  6. UPWELLING: Strong upwelling brings cold, nutrient-rich (but sometimes
 *     murky) deep water to the surface.
 *
 * Returns { score, feetEst, source, confidence, detail }
 */
export function predictVisibility({
  site,
  waveHeightM,
  swellPeriod,
  swellDirection,
  windSpeedKts,
  windDirection,
  tideHeight,
  tideTrend,
  chlorophyll,
  rainfall72h,
  upwellingIndex,
  currentSpeedMs,
  pierTurbidityNTU,
  pierChlorophyllUgL,
  pierAgeHours,
}) {
  // --- Baseline visibility by site structure ---
  // "Good day" values in feet, calibrated against Scripps Pier PIERVIZ ground
  // truth where typical/average is 10-13 ft and exceptional days reach 25-30
  // ft. Prior calibration used "perfect day" maxima that systematically
  // overestimated typical SoCal conditions by 30-50%.
  const BASE_VIS = { kelp: 26, reef: 22, rock: 20, sand: 16, pier: 14 }
  let baselineFt = 20 // default
  if (site.structure && site.structure.length > 0) {
    const sum = site.structure.reduce((s, t) => s + (BASE_VIS[t] || 20), 0)
    baselineFt = sum / site.structure.length
  }

  // --- Swell exposure: how much energy reaches this site ---
  const exposure = exposureCoefficient(swellDirection, site)

  // --- PHYSICS: bottom surge orbital velocity ---
  const diveDepthM = typicalDiveDepth(site.depthRange)
  const effectiveHs = (waveHeightM || 0) * exposure
  const surge = computeSurgeReduction({
    Hs: effectiveHs,
    Tp: swellPeriod || 10,
    diveDepthM,
    structures: site.structure,
  })

  // Surge is the PRIMARY driver. Apply directly to baseline.
  let feet = baselineFt * surge.reductionFactor

  // --- Wind effects ---
  const windOn = onshoreWindFactor(windDirection, windSpeedKts, site.orientation)
  const windOff = offshoreWindBonus(windDirection, windSpeedKts, site.orientation)

  // Onshore wind: reduces vis 10-30%
  feet *= (1 - windOn * 0.30)
  // Offshore wind: improves vis up to 10%
  feet *= (1 + windOff * 0.10)

  // --- Rainfall / runoff ---
  const runoff = runoffFactor(rainfall72h, site.nearRiverMouth)
  feet *= (1 - Math.min(runoff * 0.45, 0.6))

  // --- Pier chlorophyll modifier (age-weighted) ---
  // SCCOOS CalHABMAP samples are weekly, so we accept up to 14 days but
  // decay the weight of the penalty as the sample ages. At 0-3 days the
  // penalty is applied in full; by 14 days it is down to 30% weight and
  // the satellite value is blended in. Penalties are stronger than before
  // in the 1-4 mg/m³ range because that is where typical SoCal days sit
  // and where the old curve systematically under-penalized (Chl 1-2 only
  // docked 15%, yet PIERVIZ shows vis drops to 10-13 ft at that range).
  let pierUsed = false
  let pierAgeWeight = 0
  function pierChlMultiplier(chl) {
    if (chl > 12) return 0.22
    if (chl > 7)  return 0.35
    if (chl > 4)  return 0.50
    if (chl > 2)  return 0.65
    if (chl > 1)  return 0.80
    if (chl > 0.5) return 0.92
    return 1.00
  }
  function satChlMultiplier(chl) {
    // Satellite is coarser and noisier; apply a softer version of pier curve.
    if (chl > 10) return 0.40
    if (chl > 5)  return 0.58
    if (chl > 2)  return 0.75
    if (chl > 1)  return 0.88
    return 1.00
  }
  if (pierChlorophyllUgL != null && pierAgeHours != null && pierAgeHours < 336) {
    pierUsed = true
    // Weight: 1.0 at <=72h, linearly to 0.3 at 336h (14d).
    const ageDays = pierAgeHours / 24
    pierAgeWeight = ageDays <= 3 ? 1.0 : Math.max(0.3, 1.0 - (ageDays - 3) / 15.7)
    const pierMult = pierChlMultiplier(pierChlorophyllUgL)
    const satMult = chlorophyll != null ? satChlMultiplier(chlorophyll) : pierMult
    // Blend pier penalty with satellite as pier ages
    const blendedMult = pierMult * pierAgeWeight + satMult * (1 - pierAgeWeight)
    feet *= blendedMult
  } else if (chlorophyll != null) {
    feet *= satChlMultiplier(chlorophyll)
  }

  // --- Upwelling ---
  if (upwellingIndex != null && upwellingIndex > 200) {
    feet *= 0.88 // strong upwelling brings turbid deep water
  }

  // --- Tide trend ---
  if (tideTrend === 'incoming') feet *= 1.08  // incoming = cleaner offshore water
  if (tideTrend === 'outgoing') feet *= 0.92  // outgoing = drains murky lagoon water

  // --- Pier ground-truth anchor ---
  // The shore-station pier for each region (Scripps for SD, Newport for OC,
  // Santa Monica for LA, Stearns Wharf for SB) is the MOST RELIABLE real-world
  // visibility reference we have — it is what divers actually see when they
  // look at the underwater camera. Sites sharing that shore station are
  // dominated by the pier reading, not the other way around. A site can only
  // deviate from the pier by a bounded amount based on how different its
  // structure/exposure is and how far it is from the pier.
  //
  // Anchor weight decays exponentially with distance: 0.90 at the pier,
  // ~0.50 at 10 km, ~0.25 at 20 km, ~0.05 at 45 km.
  //
  // Hard cap: a nearby site cannot report visibility more than a structure-
  // based bonus above the pier anchor. Kelp/offshore reefs get at most
  // +6 ft over the pier reading; sandy beaches get at most +2 ft. This is
  // the key insight from the user's feedback: if Scripps pier shows 10 ft,
  // La Jolla Kelp Beds cannot be 16 ft — they are in the same water mass.
  const PIER_STATIONS = {
    SCRP: { lat: 32.8669, lng: -117.2546, name: 'Scripps', baseline: 14 },
    NEWP: { lat: 33.6061, lng: -117.9311, name: 'Newport',  baseline: 13 },
    SMON: { lat: 34.0083, lng: -118.4989, name: 'Santa Monica', baseline: 12 },
    STRW: { lat: 34.4102, lng: -119.6856, name: 'Stearns',  baseline: 14 },
    SBST: { lat: 34.4102, lng: -119.6856, name: 'Stearns',  baseline: 14 },
    SCWF: { lat: 36.9614, lng: -122.0175, name: 'Santa Cruz', baseline: 20 },
    MTRY: { lat: 36.6053, lng: -121.8917, name: 'Monterey',   baseline: 22 },
    CPLY: { lat: 35.1695, lng: -120.7425, name: 'Cal Poly',   baseline: 18 },
    TRNP: { lat: 41.0553, lng: -124.1478, name: 'Trinidad',   baseline: 25 },
  }
  let pierAnchored = false
  let pierAnchorFt = null
  let pierAnchorWeight = 0
  let pierAnchorName = null
  let visCeiling = null
  const stn = PIER_STATIONS[site.shoreStation]
  if (stn && site.lat != null && site.lng != null) {
    const distKm = haversineKm(site.lat, site.lng, stn.lat, stn.lng)
    // What the pier itself is "seeing" right now
    const chlForAnchor = pierUsed ? pierChlorophyllUgL
      : chlorophyll != null ? chlorophyll : null
    pierAnchorFt = chlForAnchor != null
      ? stn.baseline * pierChlMultiplier(chlForAnchor)
      : stn.baseline * 0.80  // slightly below baseline as default when unknown
    pierAnchorName = stn.name

    // Exponential distance decay — stays meaningful further out than linear.
    pierAnchorWeight = 0.90 * Math.exp(-distKm / 14)
    if (pierAnchorWeight > 0.05) {
      pierAnchored = true
      feet = feet * (1 - pierAnchorWeight) + pierAnchorFt * pierAnchorWeight
    }

    // --- Visibility ceiling (the key fix) ---
    // A site cannot be more than a structure-dependent bonus clearer than
    // the pier anchor — they share the same water mass. The bonus caps at
    // 6 ft and only applies when the site is kelp/offshore-reef (better
    // than the pier substrate) AND close to the pier. Fades with distance.
    const structBonus = structureClarityBonus(site.structure) // 0-6 ft
    const maxBonus = structBonus * Math.min(1, Math.exp(-distKm / 22))
    visCeiling = pierAnchorFt + maxBonus
    if (distKm < 45 && feet > visCeiling) {
      feet = visCeiling
    }
  }

  // --- Hard floor/ceiling: SoCal inshore vis realistically 1-40 ft ---
  feet = Math.max(1, Math.min(40, feet))

  // --- Confidence level ---
  const hasBuoy = waveHeightM != null && swellPeriod != null
  const hasFreshPier = pierUsed && pierAgeWeight >= 0.7 // within ~5 days
  let confidence = 'low'
  if (hasBuoy && hasFreshPier && pierAnchored) confidence = 'high'
  else if (hasBuoy && (hasFreshPier || pierAnchored)) confidence = 'medium'
  else if (hasBuoy) confidence = 'medium'

  // --- Build detail string ---
  let detail = ''
  const waveHtFt = (waveHeightM || 0) * 3.281
  if (hasBuoy) {
    detail = `${waveHtFt.toFixed(1)}ft @ ${(swellPeriod || 0).toFixed(0)}s`
    detail += ` · surge ${surge.orbitalVelMps.toFixed(2)} m/s at ${diveDepthM.toFixed(0)}m`
    if (surge.excess > 0) detail += ` (${(surge.excess).toFixed(2)} over threshold)`
  } else {
    detail = 'No buoy data available'
  }
  if (pierUsed) {
    const ageLabel = pierAgeHours < 72 ? `${Math.round(pierAgeHours)}h ago`
      : `${Math.round(pierAgeHours / 24)}d ago`
    detail += ` · pier chl ${pierChlorophyllUgL.toFixed(1)} mg/m³ (${ageLabel}, wt ${pierAgeWeight.toFixed(2)})`
  }
  if (pierAnchored) {
    detail += ` · ${pierAnchorName} anchor ${pierAnchorFt.toFixed(0)}ft (wt ${pierAnchorWeight.toFixed(2)})`
  }

  const score = ftToScore(feet)

  const source = pierAnchored ? 'scripps'  // retain 'scripps' label for any pier anchor (triggers live UI indicator)
    : pierUsed ? 'pier'
    : hasBuoy ? 'buoy'
    : 'inferred'

  return {
    score,
    feetEst: feet,
    source,
    confidence,
    detail,
  }
}

// Clarity bonus (ft) a site can realistically have OVER the pier baseline
// because of cleaner substrate / less shore runoff influence. The pier
// sits on sand and is the turbidity floor of the region. Offshore kelp/
// reef systems see a few feet better. Sandy inshore breaks see no bonus.
function structureClarityBonus(structures) {
  if (!structures || structures.length === 0) return 2
  let best = 0
  for (const s of structures) {
    if (s === 'kelp') best = Math.max(best, 6)
    else if (s === 'reef') best = Math.max(best, 5)
    else if (s === 'rock') best = Math.max(best, 4)
    else if (s === 'pier') best = Math.max(best, 0)
    else if (s === 'sand') best = Math.max(best, 2)
  }
  return best
}

// Great-circle distance between two lat/lng points in kilometers
function haversineKm(lat1, lng1, lat2, lng2) {
  const R = 6371
  const toRad = (d) => d * Math.PI / 180
  const dLat = toRad(lat2 - lat1)
  const dLng = toRad(lng2 - lng1)
  const a = Math.sin(dLat / 2) ** 2 +
            Math.cos(toRad(lat1)) * Math.cos(toRad(lat2)) * Math.sin(dLng / 2) ** 2
  return 2 * R * Math.asin(Math.sqrt(a))
}

// Numeric feet estimate (mid-point of bracket) for a 0-10 score
function scoreToFeetNumber(score) {
  const f = scoreToFeet(score)
  return (f.min + f.max) / 2
}

// Score (0-10) from a visibility estimate in feet.
// Continuous interpolation so small changes in feet produce smooth score changes.
function ftToScore(ft) {
  // Piecewise linear: (feet, score) control points
  const pts = [
    [0, 0.5], [2, 1.5], [3, 2.2], [5, 3.2], [7, 4.2],
    [10, 5.3], [15, 6.5], [20, 7.2], [25, 8.0], [30, 8.7],
    [40, 9.5], [50, 10.0],
  ]
  if (ft <= pts[0][0]) return pts[0][1]
  if (ft >= pts[pts.length - 1][0]) return pts[pts.length - 1][1]
  for (let i = 0; i < pts.length - 1; i++) {
    if (ft >= pts[i][0] && ft <= pts[i + 1][0]) {
      const t = (ft - pts[i][0]) / (pts[i + 1][0] - pts[i][0])
      return Math.round((pts[i][1] + t * (pts[i + 1][1] - pts[i][1])) * 10) / 10
    }
  }
  return 5.0
}

// Convert visibility score to estimated feet
export function scoreToFeet(score) {
  if (score >= 9) return { min: 30, max: 50, label: '30-50 ft' }
  if (score >= 8) return { min: 25, max: 35, label: '25-35 ft' }
  if (score >= 7) return { min: 20, max: 30, label: '20-30 ft' }
  if (score >= 6) return { min: 15, max: 25, label: '15-25 ft' }
  if (score >= 5) return { min: 10, max: 20, label: '10-20 ft' }
  if (score >= 4) return { min: 8, max: 15, label: '8-15 ft' }
  if (score >= 3) return { min: 5, max: 10, label: '5-10 ft' }
  if (score >= 2) return { min: 3, max: 7, label: '3-7 ft' }
  if (score >= 1) return { min: 1, max: 5, label: '1-5 ft' }
  return { min: 0, max: 3, label: '0-3 ft' }
}

/**
 * Predict fish probability score (0-10) for a given species
 */
export function predictFishProbability({
  speciesId = 'general',
  waterTempC,
  month,
  upwellingIndex,
  moonPhase,   // 0-1 (0=new, 0.5=full)
  chlorophyll,
  tideTrend,
  visibilityScore,
}) {
  const species = SPECIES.find(s => s.id === speciesId) || SPECIES[0]
  let score = 5.0

  // Seasonal baseline
  if (species.peakMonths) {
    if (species.peakMonths.includes(month)) {
      score += 2.0
    } else {
      // Check if adjacent month
      const adjacent = species.peakMonths.some(m =>
        Math.abs(m - month) <= 1 || Math.abs(m - month) >= 11
      )
      if (adjacent) score += 0.5
      else score -= 1.5
    }
  } else {
    // General: mild seasonal boost summer/fall
    if ([6, 7, 8, 9, 10].includes(month)) score += 1.0
  }

  // Temperature preference
  if (species.tempRange && waterTempC != null) {
    const [lo, hi] = species.tempRange
    if (waterTempC >= lo && waterTempC <= hi) {
      score += 2.0
    } else if (waterTempC >= lo - 2 && waterTempC <= hi + 2) {
      score += 0.5
    } else {
      score -= 2.0
    }
  }

  // Upwelling = nutrients = bait = fish
  if (upwellingIndex != null) {
    if (upwellingIndex > 150) score += 1.0
    else if (upwellingIndex > 50) score += 0.5
    else if (upwellingIndex < -50) score -= 0.5
  }

  // Moon phase influence (feeding activity around new/full)
  if (moonPhase != null) {
    const nearNewOrFull = moonPhase < 0.1 || moonPhase > 0.9 || (moonPhase > 0.4 && moonPhase < 0.6)
    if (nearNewOrFull) score += 0.8
  }

  // Chlorophyll = plankton = bait
  if (chlorophyll) {
    if (chlorophyll > 3 && chlorophyll < 15) score += 0.5
    else if (chlorophyll >= 15) score -= 0.5 // bloom = murky
  }

  // Incoming tide = feeding
  if (tideTrend === 'incoming') score += 0.5

  // Terrible visibility = fish won't be findable
  if (visibilityScore != null && visibilityScore < 3) {
    score -= 1.0
  }

  return Math.max(0, Math.min(10, Math.round(score * 10) / 10))
}

/**
 * Combined spearfishing opportunity score
 * 60% visibility, 40% fish probability
 */
export function opportunityScore(visScore, fishScore) {
  let score = visScore * 0.6 + fishScore * 0.4
  // Cap if visibility is poor
  if (visScore < 3) score = Math.min(score, 3)
  return Math.max(0, Math.min(10, Math.round(score * 10) / 10))
}

// Rating label from score
export function scoreRating(score) {
  if (score >= 8) return { label: 'Excellent', color: 'excellent' }
  if (score >= 6) return { label: 'Good', color: 'good' }
  if (score >= 4) return { label: 'Fair', color: 'fair' }
  return { label: 'Poor', color: 'poor' }
}

// Get moon phase (0-1) using suncalc-style algorithm
export function getMoonPhase(date = new Date()) {
  // Simplified moon phase calculation
  const SYNODIC = 29.53058867
  const KNOWN_NEW = new Date('2000-01-06T18:14:00Z')
  const diff = (date.getTime() - KNOWN_NEW.getTime()) / 86400000
  const phase = ((diff % SYNODIC) + SYNODIC) % SYNODIC / SYNODIC
  return phase
}

export function moonPhaseName(phase) {
  if (phase < 0.0625 || phase >= 0.9375) return { name: 'New Moon', icon: '🌑' }
  if (phase < 0.1875) return { name: 'Waxing Crescent', icon: '🌒' }
  if (phase < 0.3125) return { name: 'First Quarter', icon: '🌓' }
  if (phase < 0.4375) return { name: 'Waxing Gibbous', icon: '🌔' }
  if (phase < 0.5625) return { name: 'Full Moon', icon: '🌕' }
  if (phase < 0.6875) return { name: 'Waning Gibbous', icon: '🌖' }
  if (phase < 0.8125) return { name: 'Last Quarter', icon: '🌗' }
  return { name: 'Waning Crescent', icon: '🌘' }
}

// Determine tide trend from predictions
export function getTideTrend(predictions, now = new Date()) {
  if (!predictions || predictions.length < 2) return 'unknown'
  const nowMs = now.getTime()

  // Find surrounding predictions
  let before = null, after = null
  for (const p of predictions) {
    if (p.time.getTime() <= nowMs) before = p
    else if (!after) after = p
  }

  if (before && after) {
    return after.height > before.height ? 'incoming' : 'outgoing'
  }
  return 'unknown'
}
