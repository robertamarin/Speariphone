// ERDDAP API: SST, Chlorophyll, Upwelling Index
// All routed through proxyFetch — coastwatch.* does not send CORS headers.
import { proxyFetch } from './proxy'

const OISST_BASE = 'https://www.ncei.noaa.gov/erddap/griddap/ncdc_oisst_v2_avhrr_by_time_zlev_lat_lon'
const CHL_BASE = 'https://coastwatch.noaa.gov/erddap/griddap/noaacwNPPVIIRSSQchlaMonthly'
const UPWELLING_BASE = 'https://coastwatch.pfeg.noaa.gov/erddap/tabledap'

// ERDDAP archives lag real time. If the local clock is set ahead, requests for "future"
// dates return 404. Clamp to a safe window relative to a known archive ceiling.
function clampDate(d) {
  // Hard ceiling: today, but not after now() in real life. If clock looks unreasonable
  // (more than a year ahead of build time), fall back to a safe historical date.
  const realCutoff = new Date('2025-08-01T00:00:00Z')  // knowledge cutoff approximation
  return d.getTime() > realCutoff.getTime() + 365 * 86400000 ? realCutoff : d
}

function isoDay(d) { return d.toISOString().split('T')[0] }

export async function getSST(lat, lng) {
  const rlat = Math.round(lat * 4) / 4
  const rlng = Math.round(lng * 4) / 4

  const now = clampDate(new Date())
  const endDate = isoDay(new Date(now.getTime() - 2 * 86400000))
  const startDate = isoDay(new Date(now.getTime() - 7 * 86400000))

  const url = `${OISST_BASE}.json?sst[(${startDate}T00:00:00Z):(${endDate}T00:00:00Z)][(0)][(${rlat})][(${rlng})]`

  try {
    const res = await proxyFetch(url)
    if (!res.ok) return null
    const data = await res.json()
    const rows = data.table?.rows
    if (!rows || rows.length === 0) return null
    const latest = rows[rows.length - 1]
    return {
      time: new Date(latest[0]),
      sst: latest[3],
      sstF: latest[3] * 9 / 5 + 32,
    }
  } catch {
    return null
  }
}

export async function getChlorophyll(lat, lng) {
  const rlat = Math.round(lat * 25) / 25
  const rlng = Math.round(lng * 25) / 25

  const now = clampDate(new Date())
  const endDate = isoDay(now)
  const startDate = isoDay(new Date(now.getTime() - 90 * 86400000))

  const url = `${CHL_BASE}.json?chlor_a[(${startDate}T00:00:00Z):(${endDate}T00:00:00Z)][(${rlat})][(${rlng})]`

  try {
    const res = await proxyFetch(url)
    if (!res.ok) return null
    const data = await res.json()
    const rows = data.table?.rows
    if (!rows || rows.length === 0) return null
    const latest = rows[rows.length - 1]
    return {
      time: new Date(latest[0]),
      chlorophyll: latest[3],
    }
  } catch {
    return null
  }
}

export async function getUpwellingIndex(datasetId) {
  if (!datasetId) return null

  const now = clampDate(new Date())
  const endDate = isoDay(now)
  const startDate = isoDay(new Date(now.getTime() - 7 * 86400000))

  const url = `${UPWELLING_BASE}/${datasetId}.json?upwelling_index,time&time>=${startDate}T00:00:00Z&time<=${endDate}T00:00:00Z&orderBy("time")`

  try {
    const res = await proxyFetch(url)
    if (!res.ok) return null
    const data = await res.json()
    const rows = data.table?.rows
    if (!rows || rows.length === 0) return null
    const latest = rows[rows.length - 1]
    const values = rows.map(r => r[0]).filter(v => v != null)
    const avg = values.reduce((a, b) => a + b, 0) / values.length
    return {
      time: new Date(latest[1]),
      current: latest[0],
      weekAvg: avg,
      trend: latest[0] > avg ? 'rising' : latest[0] < avg ? 'falling' : 'stable',
    }
  } catch {
    return null
  }
}
