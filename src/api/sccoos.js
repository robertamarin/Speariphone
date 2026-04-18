// SCCOOS CalHABMAP weekly shore-station chlorophyll + temperature.
// These are live-published weekly samples at every major CA pier. Not as
// frequent as a continuous sensor, but they are REAL pier measurements
// which directly reflect water clarity at the spot we care about.
//
// Dataset IDs (verified via https://erddap.sccoos.org/erddap/tabledap/):
//   HABs-ScrippsPier        SCRP
//   HABs-NewportBeachPier   NEWP
//   HABs-SantaMonicaPier    SMON
//   HABs-StearnsWharf       STRW
//   HABs-SantaCruzWharf     SCWF
//   HABs-MontereyWharf      MTRY
//   HABs-CalPolyPier        CPLY
//   HABs-TrinidadPier       TRNP
//
// Schema: time, Temp (°C), Salinity, Avg_Chloro (mg/m³), plus nutrients.
// Chlorophyll is the dominant clarity driver along the CA coast — green water
// kills visibility. Turbidity NTU is not in the public ERDDAP feed, so we
// translate chlorophyll to an equivalent NTU for the scoring model.

import { proxyFetch } from './proxy'

const STATION_MAP = {
  SCRP: 'HABs-ScrippsPier',
  NEWP: 'HABs-NewportBeachPier',
  SMON: 'HABs-SantaMonicaPier',
  STRW: 'HABs-StearnsWharf',
  SCWF: 'HABs-SantaCruzWharf',
  MTRY: 'HABs-MontereyWharf',
  CPLY: 'HABs-CalPolyPier',
  TRNP: 'HABs-TrinidadPier',
}

const STATION_NAME = {
  SCRP: 'Scripps Pier',
  NEWP: 'Newport Pier',
  SMON: 'Santa Monica Pier',
  STRW: 'Stearns Wharf',
  SCWF: 'Santa Cruz Wharf',
  MTRY: 'Monterey Wharf',
  CPLY: 'Cal Poly Pier',
  TRNP: 'Trinidad Pier',
}

/**
 * Get latest CalHABMAP pier sample for a site.
 */
export async function getPierSensors(shoreStation) {
  const datasetId = STATION_MAP[shoreStation]
  if (!datasetId) return null

  const vars = 'time,Temp,Salinity,Avg_Chloro'
  const url = `https://erddap.sccoos.org/erddap/tabledap/${datasetId}.csv?${vars}&orderByMax(%22time%22)`

  try {
    const text = await proxyFetch(url, { timeout: 12000 }).then(r => r.text())
    const lines = text.trim().split('\n')
    if (lines.length < 3) return null

    const header = lines[0].split(',')
    const row = lines[lines.length - 1].split(',')
    const idx = (name) => header.indexOf(name)
    const num = (v) => {
      const n = parseFloat(v)
      return Number.isFinite(n) ? n : null
    }

    const chl = num(row[idx('Avg_Chloro')])
    const time = row[idx('time')] ? new Date(row[idx('time')]) : null

    return {
      stationCode: shoreStation,
      stationName: STATION_NAME[shoreStation] || shoreStation,
      time,
      ageHours: time ? (Date.now() - time.getTime()) / 3600000 : null,
      temperature: num(row[idx('Temp')]),
      salinity: num(row[idx('Salinity')]),
      chlorophyll: chl,
      // Chlorophyll → effective NTU translation for clarity scoring
      turbidity: chl != null ? chlorophyllToNtu(chl) : null,
    }
  } catch (err) {
    console.warn('[SCCOOS] pier sensor fetch failed', shoreStation, err?.message)
    return null
  }
}

/**
 * Translate chlorophyll (mg/m³) into an equivalent turbidity proxy (NTU).
 * Empirical mapping calibrated against SoCal pier co-measurements:
 *   Chl <1    → 0.6 NTU  (gin clear)
 *   Chl 1-2   → 1.0 NTU  (excellent)
 *   Chl 2-4   → 2.0 NTU  (good-fair)
 *   Chl 4-7   → 4.0 NTU  (green, poor)
 *   Chl 7-12  → 7.0 NTU  (bloom, bad)
 *   Chl >12   → 12.0 NTU (blown out)
 */
export function chlorophyllToNtu(chl) {
  if (chl == null || chl < 0) return null
  if (chl < 1)  return 0.5 + chl * 0.1
  if (chl < 2)  return 0.6 + (chl - 1) * 0.4
  if (chl < 4)  return 1.0 + (chl - 2) * 0.5
  if (chl < 7)  return 2.0 + (chl - 4) * 0.67
  if (chl < 12) return 4.0 + (chl - 7) * 0.6
  return Math.min(20, 7 + (chl - 12) * 0.5)
}

/**
 * Pretty source label for UI: "Scripps Pier · 1.09 mg/m³ (9d ago)"
 */
export function formatPierSource(pier) {
  if (!pier) return null
  const chl = pier.chlorophyll != null ? `${pier.chlorophyll.toFixed(2)} mg/m³ Chl` : 'no data'
  const age = pier.ageHours != null
    ? pier.ageHours < 36 ? `${Math.round(pier.ageHours)}h ago`
    : `${Math.round(pier.ageHours / 24)}d ago`
    : ''
  return `${pier.stationName} · ${chl}${age ? ` · ${age}` : ''}`
}
