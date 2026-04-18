import { useState, useEffect, useCallback } from 'react'
import Header from './components/Header'
import ScoreGauges from './components/ScoreGauges'
import ConditionsPanel from './components/ConditionsPanel'
import ForecastSection from './components/ForecastSection'
import TideChart from './components/TideChart'
import MapView from './components/MapView'
import Cameras from './components/Cameras'
import Resources from './components/Resources'
import Regulations from './components/Regulations'
import SITES, { COUNTIES, getSitesByCounty, getSiteById, SPECIES } from './data/sites'
import { getTidePredictions, getTideHiLo, getWaterTemperature, getWind, getAirPressure } from './api/noaa'
import { getBuoyData, getBuoySpectral } from './api/ndbc'
import { getHourlyForecast } from './api/nws'
import { getSST, getChlorophyll, getUpwellingIndex } from './api/erddap'
import { getPierSensors, formatPierSource } from './api/sccoos'
import {
  predictVisibility, predictFishProbability, opportunityScore,
  scoreToFeet, scoreRating, getMoonPhase, moonPhaseName, getTideTrend
} from './utils/scoring'
import './App.css'

function App() {
  const [selectedCounty, setSelectedCounty] = useState('San Diego')
  const [selectedSiteId, setSelectedSiteId] = useState('point-loma')
  const [selectedSpecies, setSelectedSpecies] = useState('general')
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState(null)
  const [lastUpdated, setLastUpdated] = useState(null)

  // Data state
  const [conditions, setConditions] = useState(null)
  const [scores, setScores] = useState(null)
  const [tidePredictions, setTidePredictions] = useState([])
  const [tideHiLo, setTideHiLo] = useState([])
  const [forecast, setForecast] = useState([])

  const site = getSiteById(selectedSiteId)
  const countySites = getSitesByCounty(selectedCounty)

  // Only show species whose peak season includes the current month
  const currentMonth = new Date().getMonth() + 1
  const seasonalSpecies = SPECIES.filter(sp =>
    !sp.peakMonths || sp.peakMonths.includes(currentMonth)
  )

  // Reset to 'general' if the selected species is now out of season
  useEffect(() => {
    const month = new Date().getMonth() + 1
    const inSeason = SPECIES.filter(sp => !sp.peakMonths || sp.peakMonths.includes(month))
    if (!inSeason.find(sp => sp.id === selectedSpecies)) {
      setSelectedSpecies('general')
    }
  }, []) // eslint-disable-line react-hooks/exhaustive-deps

  // Auto-select the closest dive site to the user's current location (once, on mount).
  // Runs quietly: if the user denies permission or it errors, we just keep the default site.
  useEffect(() => {
    if (!navigator.geolocation) return
    navigator.geolocation.getCurrentPosition(
      (pos) => {
        const { latitude, longitude } = pos.coords
        let closest = null
        let closestDist = Infinity
        for (const s of SITES) {
          const d = haversineKm(latitude, longitude, s.lat, s.lng)
          if (d < closestDist) { closestDist = d; closest = s }
        }
        if (closest) {
          setSelectedCounty(closest.county)
          setSelectedSiteId(closest.id)
        }
      },
      () => {},
      { maximumAge: 10 * 60 * 1000, timeout: 6000 }
    )
  }, [])

  const fetchData = useCallback(async () => {
    if (!site) return
    setLoading(true)
    setError(null)

    try {
      // Fetch all data in parallel
      const results = await Promise.allSettled([
        getBuoyData(site.ndbcBuoy),
        getBuoySpectral(site.ndbcBuoy),
        getWaterTemperature(site.tideStation),
        getWind(site.tideStation),
        getAirPressure(site.tideStation),
        getTidePredictions(site.tideStation, 2),
        getTideHiLo(site.tideStation, 5),
        getHourlyForecast(site.nwsGridOffice, site.nwsGridX, site.nwsGridY),
        getSST(site.erddapLat, site.erddapLng),
        getChlorophyll(site.erddapLat, site.erddapLng),
        getUpwellingIndex(site.upwellingDataset),
        getPierSensors(site.shoreStation),
      ])

      const [
        buoyResult, spectralResult, waterTempResult, windResult,
        pressureResult, tideResult, hiloResult, forecastResult,
        sstResult, chlResult, upwellingResult, pierResult
      ] = results.map(r => r.status === 'fulfilled' ? r.value : null)

      // Build conditions object
      const buoy = buoyResult
      const spectral = spectralResult
      const waterTemp = waterTempResult
      const wind = windResult
      const pressure = pressureResult
      const tides = tideResult || []
      const hilo = hiloResult || []
      const hourly = forecastResult || []
      const sst = sstResult
      const chl = chlResult
      const upwelling = upwellingResult

      setTidePredictions(tides)
      setTideHiLo(hilo)
      setForecast(hourly)

      const now = new Date()
      const moonPhase = getMoonPhase(now)
      const moon = moonPhaseName(moonPhase)
      const tideTrend = getTideTrend(tides, now)

      // Use best available water temp
      const bestWaterTempC = sst?.sst ?? buoy?.waterTemp ?? (waterTemp ? (waterTemp.tempF - 32) * 5 / 9 : null)
      const bestWaterTempF = bestWaterTempC != null ? bestWaterTempC * 9 / 5 + 32 : null

      // Compute rainfall from forecast (approximate 72h total)
      const rainfall72h = hourly
        .filter(h => h.time <= new Date(now.getTime() + 72 * 3600000))
        .reduce((sum, h) => sum + (h.precipProb > 50 ? 0.05 : 0), 0)

      const pier = pierResult
      const conds = {
        buoy,
        spectral,
        waterTemp: { tempC: bestWaterTempC, tempF: bestWaterTempF, source: sst ? 'satellite' : buoy?.waterTemp ? 'buoy' : 'pier' },
        wind: wind || (buoy ? { speed: buoy.windSpeedKts, direction: buoy.windDirection, dirStr: degToCompass(buoy.windDirection), gusts: buoy.windGustKts } : null),
        pressure: pressure || (buoy ? { pressure: buoy.pressure } : null),
        moonPhase,
        moon,
        tideTrend,
        chlorophyll: pier?.chlorophyll ?? chl?.chlorophyll,
        upwelling: upwelling?.current,
        upwellingTrend: upwelling?.trend,
        rainfall72h,
        currentTideHeight: tides.length > 0 ? interpolateTide(tides, now) : null,
        pier,
      }

      setConditions(conds)

      // Compute scores
      const vis = predictVisibility({
        site,
        waveHeightM: buoy?.waveHeight,
        swellPeriod: spectral?.swellPeriod || buoy?.dominantPeriod,
        swellDirection: spectral?.swellDirection || buoy?.waveDirection,
        windSpeedKts: conds.wind?.speed,
        windDirection: conds.wind?.dirStr || conds.wind?.direction,
        tideHeight: conds.currentTideHeight,
        tideTrend,
        chlorophyll: chl?.chlorophyll,
        rainfall72h,
        upwellingIndex: upwelling?.current,
        pierTurbidityNTU: pier?.turbidity,
        pierChlorophyllUgL: pier?.chlorophyll,
        pierAgeHours: pier?.ageHours,
      })

      const fishScore = predictFishProbability({
        speciesId: selectedSpecies,
        waterTempC: bestWaterTempC,
        month: now.getMonth() + 1,
        upwellingIndex: upwelling?.current,
        moonPhase,
        chlorophyll: chl?.chlorophyll,
        tideTrend,
        visibilityScore: vis.score,
      })

      const oppScore = opportunityScore(vis.score, fishScore)

      // Visibility range: narrower when confidence is higher
      const rangeHalf = vis.confidence === 'high' ? 2 : vis.confidence === 'medium' ? 4 : 6
      const feetLo = Math.max(1, Math.round(vis.feetEst - rangeHalf))
      const feetHi = Math.round(vis.feetEst + rangeHalf)

      setScores({
        visibility: vis.score,
        visibilityFeet: { label: `${feetLo}-${feetHi} ft` },
        visibilityRating: scoreRating(vis.score),
        visibilitySource: vis.source,
        visibilityConfidence: vis.confidence,
        visibilityDetail: vis.detail,
        fish: fishScore,
        fishRating: scoreRating(fishScore),
        opportunity: oppScore,
        opportunityRating: scoreRating(oppScore),
      })

      setLastUpdated(new Date())
    } catch (err) {
      console.error('Failed to fetch conditions:', err)
      setError('Failed to load some data. Showing available information.')
    } finally {
      setLoading(false)
    }
  }, [site, selectedSpecies])

  useEffect(() => {
    fetchData()
  }, [fetchData])

  // Auto-refresh every 30 minutes
  useEffect(() => {
    const interval = setInterval(fetchData, 30 * 60 * 1000)
    return () => clearInterval(interval)
  }, [fetchData])

  const handleCountyChange = (county) => {
    setSelectedCounty(county)
    const sites = getSitesByCounty(county)
    if (sites.length > 0) setSelectedSiteId(sites[0].id)
  }

  return (
    <div className="app">
      <Header
        counties={COUNTIES}
        selectedCounty={selectedCounty}
        onCountyChange={handleCountyChange}
        sites={countySites}
        selectedSiteId={selectedSiteId}
        onSiteChange={setSelectedSiteId}
        species={seasonalSpecies}
        selectedSpecies={selectedSpecies}
        onSpeciesChange={setSelectedSpecies}
        onRefresh={fetchData}
        loading={loading}
        site={site}
        scores={scores}
        lastUpdated={lastUpdated}
      />

      <main className="main-content container">
        {error && <div className="error-banner">{error}</div>}

        <ScoreGauges
          scores={scores}
          loading={loading}
          selectedSpecies={SPECIES.find(s => s.id === selectedSpecies)}
        />

        <ConditionsPanel
          conditions={conditions}
          site={site}
          loading={loading}
        />

        <Cameras />

        <Regulations />

        <Resources />

        <TideChart
          predictions={tidePredictions}
          hiLo={tideHiLo}
          currentHeight={conditions?.currentTideHeight}
        />

        <ForecastSection
          forecast={forecast}
          site={site}
          selectedSpecies={selectedSpecies}
          conditions={conditions}
        />

        <MapView
          sites={SITES}
          selectedSiteId={selectedSiteId}
          onSiteSelect={setSelectedSiteId}
        />

        <footer className="app-footer">
          <p>
            Data: NOAA CO-OPS, NDBC, NWS, ERDDAP/OISST, VIIRS, PFEL
          </p>
          <p className="disclaimer">
            Predictions are best-effort estimates. Always verify conditions before diving.
          </p>
        </footer>
      </main>
    </div>
  )
}

// Helpers
function degToCompass(deg) {
  if (deg == null) return ''
  const dirs = ['N', 'NNE', 'NE', 'ENE', 'E', 'ESE', 'SE', 'SSE', 'S', 'SSW', 'SW', 'WSW', 'W', 'WNW', 'NW', 'NNW']
  return dirs[Math.round(deg / 22.5) % 16]
}

function haversineKm(lat1, lng1, lat2, lng2) {
  const R = 6371
  const toRad = (d) => (d * Math.PI) / 180
  const dLat = toRad(lat2 - lat1)
  const dLng = toRad(lng2 - lng1)
  const a = Math.sin(dLat / 2) ** 2 +
    Math.cos(toRad(lat1)) * Math.cos(toRad(lat2)) * Math.sin(dLng / 2) ** 2
  return 2 * R * Math.asin(Math.sqrt(a))
}

function interpolateTide(predictions, now) {
  const t = now.getTime()
  for (let i = 0; i < predictions.length - 1; i++) {
    const a = predictions[i]
    const b = predictions[i + 1]
    if (a.time.getTime() <= t && b.time.getTime() >= t) {
      const ratio = (t - a.time.getTime()) / (b.time.getTime() - a.time.getTime())
      return a.height + (b.height - a.height) * ratio
    }
  }
  return predictions[0]?.height ?? null
}

export default App
