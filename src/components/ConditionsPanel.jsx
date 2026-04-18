import './ConditionsPanel.css'

function ConditionCard({ icon, label, value, sub, loading, accent, big }) {
  return (
    <div className={`cond-card ${accent ? `cond-${accent}` : ''} ${big ? 'cond-big' : ''}`}>
      <div className="cond-card-head">
        <span className="cond-icon">{icon}</span>
        <span className="cond-label">{label}</span>
      </div>
      <div className="cond-card-body">
        {loading ? (
          <div className="skeleton skeleton-line" />
        ) : value ? (
          <div className="cond-value">{value}</div>
        ) : (
          <div className="cond-empty">No data</div>
        )}
        {!loading && sub && <div className="cond-sub">{sub}</div>}
      </div>
    </div>
  )
}

export default function ConditionsPanel({ conditions, site, loading }) {
  const c = conditions
  const buoy = c?.buoy
  const spectral = c?.spectral

  // Swell
  const swellHeight = buoy?.waveHeightFt
  const swellPeriod = spectral?.swellPeriod ?? buoy?.dominantPeriod
  const swellDir = spectral?.swellDirection ?? (buoy?.waveDirection != null ? degToDir(buoy.waveDirection) : null)
  const swellMain = swellHeight != null ? `${swellHeight.toFixed(1)} ft` : null
  const swellSub = swellHeight != null
    ? `${swellPeriod ? swellPeriod.toFixed(0) + 's' : '—'} · ${swellDir || '—'}`
    : null

  // Wind
  const windMain = c?.wind?.speed != null ? `${c.wind.speed.toFixed(0)} kts` : null
  const windSub = c?.wind?.speed != null
    ? `${c.wind.dirStr || ''}${c.wind.gusts ? ' · gust ' + c.wind.gusts.toFixed(0) : ''}`
    : null

  // Water temp
  const waterMain = c?.waterTemp?.tempF != null ? `${c.waterTemp.tempF.toFixed(1)}°F` : null
  const waterSub = c?.waterTemp?.tempC != null
    ? `${c.waterTemp.tempC.toFixed(1)}°C · ${c.waterTemp.source}`
    : null

  // Tide
  const tideMain = c?.currentTideHeight != null ? `${c.currentTideHeight.toFixed(2)} ft` : null
  const tideSub = c?.tideTrend ? `${c.tideTrend === 'incoming' ? '↑ incoming' : '↓ outgoing'}` : null

  // Moon
  const moonMain = c?.moon ? `${c.moon.icon} ${c.moon.name}` : null
  const moonSub = c?.moonPhase != null ? `${(c.moonPhase * 100).toFixed(0)}% cycle` : null

  // Pressure
  const pressureMain = c?.pressure?.pressure != null ? `${c.pressure.pressure.toFixed(0)} mb` : null

  // Chlorophyll
  const chlMain = c?.chlorophyll != null ? `${c.chlorophyll.toFixed(2)}` : null
  const chlSub = c?.chlorophyll != null ? 'mg/m³ · plankton' : null

  // Upwelling
  const upwellMain = c?.upwelling != null ? `${c.upwelling.toFixed(0)}` : null
  const upwellSub = c?.upwellingTrend ? `${c.upwellingTrend} · m³/s/100m` : null

  // Rain estimate
  const rainMain = c?.rainfall72h != null ? `${c.rainfall72h.toFixed(2)} in` : null
  const rainSub = c?.rainfall72h > 0.1 ? '⚠ runoff likely' : 'past 72h'

  return (
    <section className="conditions-panel glass-card">
      <div className="section-header">
        <div>
          <h2 className="section-title"><span className="title-icon">📊</span> Live Conditions</h2>
          <span className="section-subtitle">Real-time sensors at {site?.name}</span>
        </div>
      </div>

      <div className="conditions-grid">
        <ConditionCard icon="🌊" label="Swell"        value={swellMain}    sub={swellSub}    loading={loading} accent="ocean" big />
        <ConditionCard icon="💨" label="Wind"         value={windMain}     sub={windSub}     loading={loading} />
        <ConditionCard icon="🌡️" label="Water Temp"   value={waterMain}    sub={waterSub}    loading={loading} accent="warm" />
        <ConditionCard icon="🌀" label="Tide"         value={tideMain}     sub={tideSub}     loading={loading} accent="ocean" />
        <ConditionCard icon="🌙" label="Moon"         value={moonMain}     sub={moonSub}     loading={loading} />
        <ConditionCard icon="🌫️" label="Pressure"     value={pressureMain} sub="atmospheric" loading={loading} />
        <ConditionCard icon="🦠" label="Chlorophyll"  value={chlMain}      sub={chlSub}      loading={loading} accent="bio" />
        <ConditionCard icon="⬆️" label="Upwelling"    value={upwellMain}   sub={upwellSub}   loading={loading} accent="bio" />
        <ConditionCard icon="🌧️" label="Recent Rain"  value={rainMain}     sub={rainSub}     loading={loading} />
      </div>
    </section>
  )
}

function degToDir(deg) {
  const dirs = ['N', 'NNE', 'NE', 'ENE', 'E', 'ESE', 'SE', 'SSE', 'S', 'SSW', 'SW', 'WSW', 'W', 'WNW', 'NW', 'NNW']
  return dirs[Math.round(deg / 22.5) % 16]
}
