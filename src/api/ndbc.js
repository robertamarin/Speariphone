// NDBC Buoy Data: Wave height, swell period/direction, wind, SST
// NDBC does not send CORS headers, so we route through proxyFetch.
import { proxyFetch } from './proxy'
const NDBC_BASE = 'https://www.ndbc.noaa.gov/data/realtime2'

// Parse NDBC fixed-width text data
function parseNdbcTxt(text) {
  const lines = text.trim().split('\n')
  if (lines.length < 3) return []

  // First two lines are headers
  const headers = lines[0].replace(/^#\s*/, '').trim().split(/\s+/)
  const results = []

  for (let i = 2; i < Math.min(lines.length, 50); i++) {
    const vals = lines[i].trim().split(/\s+/)
    if (vals.length < headers.length) continue

    const row = {}
    headers.forEach((h, idx) => {
      row[h] = vals[idx]
    })
    results.push(row)
  }
  return results
}

function parseMM(val) {
  const n = parseFloat(val)
  return isNaN(n) || val === 'MM' || val === '99.0' || val === '999' || val === '9999.0' ? null : n
}

export async function getBuoyData(stationId) {
  const url = `${NDBC_BASE}/${stationId}.txt`
  const res = await proxyFetch(url)
  if (!res.ok) throw new Error(`NDBC fetch failed: ${res.status}`)
  const text = await res.text()
  const rows = parseNdbcTxt(text)

  if (rows.length === 0) return null

  // Most recent observation
  const r = rows[0]
  const year = r.YY || r['#YY']
  const time = new Date(`${year}-${r.MM}-${r.DD}T${r.hh}:${r.mm}:00Z`)

  return {
    time,
    // Wave data
    waveHeight: parseMM(r.WVHT),         // significant wave height (m)
    waveHeightFt: parseMM(r.WVHT) ? parseMM(r.WVHT) * 3.281 : null,
    dominantPeriod: parseMM(r.DPD),       // dominant wave period (s)
    avgPeriod: parseMM(r.APD),            // average period (s)
    waveDirection: parseMM(r.MWD),        // mean wave direction (deg)
    // Wind data
    windSpeed: parseMM(r.WSPD),           // wind speed (m/s)
    windSpeedKts: parseMM(r.WSPD) ? parseMM(r.WSPD) * 1.944 : null,
    windDirection: parseMM(r.WDIR),       // wind direction (deg)
    windGust: parseMM(r.GST),             // gust speed (m/s)
    windGustKts: parseMM(r.GST) ? parseMM(r.GST) * 1.944 : null,
    // Temperature / pressure
    airTemp: parseMM(r.ATMP),             // air temp (°C)
    waterTemp: parseMM(r.WTMP),           // water temp (°C)
    waterTempF: parseMM(r.WTMP) ? parseMM(r.WTMP) * 9 / 5 + 32 : null,
    pressure: parseMM(r.PRES),            // pressure (hPa)
    dewPoint: parseMM(r.DEWP),
    visibility: parseMM(r.VIS),           // nautical miles
  }
}

// Get spectral data for swell breakdown
export async function getBuoySpectral(stationId) {
  const url = `${NDBC_BASE}/${stationId}.spec`
  try {
    const res = await proxyFetch(url)
    if (!res.ok) return null
    const text = await res.text()
    const rows = parseNdbcTxt(text)
    if (rows.length === 0) return null

    const r = rows[0]
    return {
      significantHeight: parseMM(r.WVHT),
      swellHeight: parseMM(r.SwH),
      swellPeriod: parseMM(r.SwP),
      swellDirection: parseMM(r.SwD) || r.SwD,
      windWaveHeight: parseMM(r.WWH),
      windWavePeriod: parseMM(r.WWP),
      windWaveDirection: parseMM(r.WWD) || r.WWD,
    }
  } catch {
    return null
  }
}

// Get recent history (last 24h) for trend charts
export async function getBuoyHistory(stationId, hours = 24) {
  const url = `${NDBC_BASE}/${stationId}.txt`
  const res = await proxyFetch(url)
  if (!res.ok) return []
  const text = await res.text()
  const rows = parseNdbcTxt(text)

  const cutoff = new Date(Date.now() - hours * 3600000)
  return rows
    .map(r => {
      const year = r.YY || r['#YY']
      const time = new Date(`${year}-${r.MM}-${r.DD}T${r.hh}:${r.mm}:00Z`)
      return {
        time,
        waveHeight: parseMM(r.WVHT),
        waveHeightFt: parseMM(r.WVHT) ? parseMM(r.WVHT) * 3.281 : null,
        windSpeed: parseMM(r.WSPD),
        windSpeedKts: parseMM(r.WSPD) ? parseMM(r.WSPD) * 1.944 : null,
        waterTemp: parseMM(r.WTMP),
      }
    })
    .filter(r => r.time >= cutoff)
    .reverse()
}
