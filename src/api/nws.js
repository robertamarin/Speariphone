// National Weather Service API: Forecasts, wind, precipitation, alerts
const NWS_BASE = 'https://api.weather.gov'
const HEADERS = {
  'User-Agent': '(DiveConditions, contact@example.com)',
  'Accept': 'application/geo+json',
}

async function fetchNWS(path) {
  const res = await fetch(`${NWS_BASE}${path}`, { headers: HEADERS })
  if (!res.ok) throw new Error(`NWS API error: ${res.status}`)
  return res.json()
}

// Get hourly forecast for a grid point
export async function getHourlyForecast(office, gridX, gridY) {
  const data = await fetchNWS(`/gridpoints/${office}/${gridX},${gridY}/forecast/hourly`)
  return (data.properties?.periods || []).map(p => ({
    time: new Date(p.startTime),
    temp: p.temperature,
    tempUnit: p.temperatureUnit,
    windSpeed: parseWindSpeed(p.windSpeed),
    windDirection: p.windDirection,
    shortForecast: p.shortForecast,
    icon: p.icon,
    precipProb: p.probabilityOfPrecipitation?.value || 0,
    humidity: p.relativeHumidity?.value || null,
    isDaytime: p.isDaytime,
  }))
}

// Get 12-hour period forecast
export async function getPeriodForecast(office, gridX, gridY) {
  const data = await fetchNWS(`/gridpoints/${office}/${gridX},${gridY}/forecast`)
  return (data.properties?.periods || []).map(p => ({
    name: p.name,
    time: new Date(p.startTime),
    temp: p.temperature,
    tempUnit: p.temperatureUnit,
    windSpeed: parseWindSpeed(p.windSpeed),
    windDirection: p.windDirection,
    shortForecast: p.shortForecast,
    detailedForecast: p.detailedForecast,
    icon: p.icon,
    precipProb: p.probabilityOfPrecipitation?.value || 0,
    isDaytime: p.isDaytime,
  }))
}

// Get gridpoint raw data (includes quantitative precipitation forecast)
export async function getGridpointData(office, gridX, gridY) {
  const data = await fetchNWS(`/gridpoints/${office}/${gridX},${gridY}`)
  const props = data.properties || {}
  return {
    quantitativePrecipitation: extractTimeSeries(props.quantitativePrecipitation),
    windSpeed: extractTimeSeries(props.windSpeed),
    windDirection: extractTimeSeries(props.windDirection),
    waveHeight: extractTimeSeries(props.waveHeight),
    pressure: extractTimeSeries(props.pressure),
    visibility: extractTimeSeries(props.visibility),
  }
}

// Get active weather/marine alerts for California
export async function getAlerts() {
  const data = await fetchNWS('/alerts/active?area=CA')
  return (data.features || []).map(f => ({
    id: f.id,
    event: f.properties.event,
    headline: f.properties.headline,
    description: f.properties.description,
    severity: f.properties.severity,
    urgency: f.properties.urgency,
    areas: f.properties.areaDesc,
    onset: f.properties.onset ? new Date(f.properties.onset) : null,
    expires: f.properties.expires ? new Date(f.properties.expires) : null,
  }))
}

function extractTimeSeries(obj) {
  if (!obj?.values) return []
  return obj.values.map(v => ({
    time: new Date(v.validTime.split('/')[0]),
    value: v.value,
  }))
}

function parseWindSpeed(str) {
  if (!str) return 0
  const match = str.match(/(\d+)/)
  return match ? parseInt(match[1], 10) : 0
}
