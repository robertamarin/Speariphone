import { useMemo } from 'react'
import { predictVisibility, predictFishProbability, opportunityScore, scoreRating, scoreToFeet, getMoonPhase, getTideTrend } from '../utils/scoring'
import './ForecastSection.css'

export default function ForecastSection({ forecast, site, selectedSpecies, conditions }) {
  const dailyForecasts = useMemo(() => {
    if (!forecast || forecast.length === 0 || !site) return []

    // Group by day
    const days = {}
    forecast.forEach(h => {
      const key = h.time.toLocaleDateString('en-US', { weekday: 'short', month: 'short', day: 'numeric' })
      if (!days[key]) days[key] = { label: key, date: new Date(h.time), slots: [] }
      days[key].slots.push(h)
    })

    // For each day, pick 3 slots: Morning (7am), Noon (12pm), Evening (5pm)
    return Object.values(days).slice(0, 5).map(day => {
      const slots = [7, 12, 17].map(targetHour => {
        const slot = day.slots.reduce((best, h) =>
          Math.abs(h.time.getHours() - targetHour) < Math.abs(best.time.getHours() - targetHour) ? h : best
        , day.slots[0])

        // Compute scores for this forecast slot
        const moonPhase = getMoonPhase(slot.time)
        const vis = predictVisibility({
          site,
          waveHeightM: conditions?.buoy?.waveHeight,
          swellPeriod: conditions?.spectral?.swellPeriod || conditions?.buoy?.dominantPeriod,
          swellDirection: conditions?.spectral?.swellDirection || conditions?.buoy?.waveDirection,
          windSpeedKts: slot.windSpeed,
          windDirection: slot.windDirection,
          tideHeight: null,
          tideTrend: 'unknown',
          chlorophyll: conditions?.chlorophyll,
          rainfall72h: slot.precipProb > 50 ? 0.3 : 0,
          upwellingIndex: conditions?.upwelling,
          pierTurbidityNTU: conditions?.pier?.turbidity,
          pierChlorophyllUgL: conditions?.pier?.chlorophyll,
          pierAgeHours: conditions?.pier?.ageHours,
        })
        const visScore = vis.score

        const fishScore = predictFishProbability({
          speciesId: selectedSpecies,
          waterTempC: conditions?.waterTemp?.tempC,
          month: slot.time.getMonth() + 1,
          upwellingIndex: conditions?.upwelling,
          moonPhase,
          chlorophyll: conditions?.chlorophyll,
          tideTrend: 'unknown',
          visibilityScore: visScore,
        })

        const oppScore = opportunityScore(visScore, fishScore)
        const visFeet = { label: `${Math.round(vis.feetEst - 4)}-${Math.round(vis.feetEst + 4)} ft` }

        return {
          label: targetHour === 7 ? 'Morning' : targetHour === 12 ? 'Noon' : 'Evening',
          hour: slot,
          visScore,
          fishScore,
          oppScore,
          visFeet,
          rating: scoreRating(oppScore),
        }
      })

      // Find best slot
      const best = slots.reduce((a, b) => a.oppScore > b.oppScore ? a : b)

      return { ...day, timeSlots: slots, bestSlot: best.label }
    })
  }, [forecast, site, selectedSpecies, conditions])

  if (dailyForecasts.length === 0) {
    return (
      <section className="forecast-section glass-card">
        <div className="section-header">
          <h2 className="section-title"><span className="title-icon">🗓️</span> 5-Day Forecast</h2>
        </div>
        <div className="forecast-empty">Forecast data loading...</div>
      </section>
    )
  }

  return (
    <section className="forecast-section glass-card fade-in">
      <div className="section-header">
        <div>
          <h2 className="section-title"><span className="title-icon">🗓️</span> 5-Day Forecast</h2>
          <span className="section-subtitle">Best windows highlighted per day</span>
        </div>
      </div>
      <div className="forecast-days">
        {dailyForecasts.map((day, i) => (
          <div key={i} className="forecast-day">
            <div className="forecast-day-label">
              <span>{day.label}</span>
              <span className="day-best-tag">Best {day.bestSlot}</span>
            </div>
            <div className="forecast-slots">
              {day.timeSlots.map((slot, j) => (
                <div
                  key={j}
                  className={`forecast-slot ${slot.label === day.bestSlot ? 'best-slot' : ''}`}
                >
                  {slot.label === day.bestSlot && <span className="best-marker" title="Best time">*</span>}
                  <div className="slot-label">{slot.label}</div>
                  <div className={`slot-score score-${slot.rating.color}`}>
                    {slot.oppScore.toFixed(1)}
                  </div>
                  <div className="slot-vis">{slot.visFeet.label}</div>
                  <div className="slot-wind">
                    {slot.hour.windSpeed} mph {slot.hour.windDirection}
                  </div>
                  <div className="slot-weather">{slot.hour.shortForecast}</div>
                </div>
              ))}
            </div>
          </div>
        ))}
      </div>
    </section>
  )
}
