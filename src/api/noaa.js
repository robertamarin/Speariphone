// NOAA CO-OPS API: Tides, water levels, water temperature, wind
const COOPS_BASE = 'https://api.tidesandcurrents.noaa.gov/api/prod/datagetter'

function buildCoopsUrl(params) {
  const defaults = {
    units: 'english',
    time_zone: 'lst_ldt',
    format: 'json',
    application: 'dive_conditions',
  }
  const merged = { ...defaults, ...params }
  const qs = Object.entries(merged)
    .map(([k, v]) => `${k}=${encodeURIComponent(v)}`)
    .join('&')
  return `${COOPS_BASE}?${qs}`
}

async function fetchCoops(params) {
  const url = buildCoopsUrl(params)
  const res = await fetch(url)
  if (!res.ok) throw new Error(`CO-OPS API error: ${res.status}`)
  const data = await res.json()
  if (data.error) throw new Error(data.error.message)
  return data
}

// Get today's tide predictions (hourly)
export async function getTidePredictions(stationId, days = 2) {
  const now = new Date()
  const begin = formatDate(now)
  const end = formatDate(new Date(now.getTime() + days * 86400000))
  const data = await fetchCoops({
    station: stationId,
    product: 'predictions',
    datum: 'MLLW',
    interval: 'h',
    begin_date: begin,
    end_date: end,
  })
  return (data.predictions || []).map(p => ({
    time: new Date(p.t),
    height: parseFloat(p.v),
  }))
}

// Get hi/lo tide events
export async function getTideHiLo(stationId, days = 5) {
  const now = new Date()
  const begin = formatDate(now)
  const end = formatDate(new Date(now.getTime() + days * 86400000))
  const data = await fetchCoops({
    station: stationId,
    product: 'predictions',
    datum: 'MLLW',
    interval: 'hilo',
    begin_date: begin,
    end_date: end,
  })
  return (data.predictions || []).map(p => ({
    time: new Date(p.t),
    height: parseFloat(p.v),
    type: p.type, // 'H' or 'L'
  }))
}

// Get current water level observations
export async function getWaterLevel(stationId) {
  const data = await fetchCoops({
    station: stationId,
    product: 'water_level',
    datum: 'MLLW',
    date: 'latest',
  })
  const d = data.data?.[0]
  return d ? { time: new Date(d.t), level: parseFloat(d.v) } : null
}

// Get water temperature
export async function getWaterTemperature(stationId) {
  const data = await fetchCoops({
    station: stationId,
    product: 'water_temperature',
    date: 'latest',
  })
  const d = data.data?.[0]
  return d ? { time: new Date(d.t), tempF: parseFloat(d.v), tempC: (parseFloat(d.v) - 32) * 5 / 9 } : null
}

// Get wind observations
export async function getWind(stationId) {
  const data = await fetchCoops({
    station: stationId,
    product: 'wind',
    date: 'latest',
  })
  const d = data.data?.[0]
  if (!d) return null
  return {
    time: new Date(d.t),
    speed: parseFloat(d.s),     // knots
    direction: parseFloat(d.d), // degrees
    dirStr: d.dr,               // e.g. "NW"
    gusts: parseFloat(d.g),
  }
}

// Get air pressure
export async function getAirPressure(stationId) {
  const data = await fetchCoops({
    station: stationId,
    product: 'air_pressure',
    date: 'latest',
  })
  const d = data.data?.[0]
  return d ? { time: new Date(d.t), pressure: parseFloat(d.v) } : null
}

// Get visibility
export async function getVisibilityObs(stationId) {
  const data = await fetchCoops({
    station: stationId,
    product: 'visibility',
    date: 'latest',
  })
  const d = data.data?.[0]
  return d ? { time: new Date(d.t), visibility: parseFloat(d.v) } : null
}

function formatDate(d) {
  const y = d.getFullYear()
  const m = String(d.getMonth() + 1).padStart(2, '0')
  const day = String(d.getDate()).padStart(2, '0')
  return `${y}${m}${day}`
}
