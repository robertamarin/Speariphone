import './Header.css'

export default function Header({
  counties, selectedCounty, onCountyChange,
  sites, selectedSiteId, onSiteChange,
  species, selectedSpecies, onSpeciesChange,
  onRefresh, loading,
  site, scores, lastUpdated,
}) {
  const score = scores?.opportunity
  const rating = scores?.opportunityRating
  const ratingClass = rating?.color ?? 'fair'

  return (
    <header className="hero">
      <nav className="hero-nav container">
        <a className="brand" href={import.meta.env.BASE_URL} aria-label="Spearo · Spearfishing Conditions">
          <img
            src={`${import.meta.env.BASE_URL}spearo-logo.png`}
            alt="Spearo · Spearfishing Conditions"
            className="brand-logo"
            width="220"
            height="120"
          />
          <span className="brand-tag">California Dive Intelligence</span>
        </a>

        <div className="nav-actions">
          {lastUpdated && (
            <span className="updated-pill">
              <span className="updated-dot"></span>
              {formatUpdated(lastUpdated)}
            </span>
          )}
          <button
            className="refresh-btn"
            onClick={onRefresh}
            disabled={loading}
            aria-label="Refresh"
            title="Refresh data"
          >
            <svg className={loading ? 'spinning' : ''} width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
              <polyline points="23 4 23 10 17 10" />
              <polyline points="1 20 1 14 7 14" />
              <path d="M3.51 9a9 9 0 0 1 14.85-3.36L23 10M1 14l4.64 4.36A9 9 0 0 0 20.49 15" />
            </svg>
          </button>
        </div>
      </nav>

      <div className="hero-content container">
        <div className="hero-main">
          <div className="hero-location">
            <span className="loc-county">{site?.county} County · CA</span>
            <h1 className="loc-name">{site?.name ?? 'Loading...'}</h1>
            {site?.description && <p className="loc-desc">{site.description}</p>}
            {site && (
              <div className="loc-meta">
                <span className="meta-chip">📍 {site.lat.toFixed(3)}°, {site.lng.toFixed(3)}°</span>
                <span className="meta-chip">🧭 Faces {site.orientation}</span>
                <span className="meta-chip">📏 {site.depthRange[0]}–{site.depthRange[1]} ft</span>
                <span className="meta-chip">🌿 {site.structure.slice(0, 3).join(' · ')}</span>
              </div>
            )}
          </div>

          {score != null && (
            <div className={`hero-score score-${ratingClass}`}>
              <div className="hs-label">Spearfishing Score</div>
              <div className="hs-value">
                <span className="hs-number">{score.toFixed(1)}</span>
                <span className="hs-max">/ 10</span>
              </div>
              <div className="hs-rating">{rating?.label}</div>
            </div>
          )}
        </div>

        <div className="hero-controls glass-card">
          <div className="control-group">
            <label className="control-label">County</label>
            <select className="select-control" value={selectedCounty} onChange={e => onCountyChange(e.target.value)}>
              {counties.map(c => <option key={c} value={c}>{c}</option>)}
            </select>
          </div>
          <div className="control-group control-group-grow">
            <label className="control-label">Dive Site</label>
            <select className="select-control" value={selectedSiteId} onChange={e => onSiteChange(e.target.value)}>
              {sites.map(s => <option key={s.id} value={s.id}>{s.name}</option>)}
            </select>
          </div>
          <div className="control-group control-group-species">
            <label className="control-label">Targeting</label>
            <div className="species-pills">
              {species.map(sp => (
                <button
                  key={sp.id}
                  className={`species-pill ${selectedSpecies === sp.id ? 'active' : ''}`}
                  onClick={() => onSpeciesChange(sp.id)}
                  title={sp.name}
                >
                  <span className="species-icon">{sp.icon}</span>
                  <span className="species-name">{sp.name}</span>
                </button>
              ))}
            </div>
          </div>
        </div>
      </div>
    </header>
  )
}

function formatUpdated(d) {
  const diff = (Date.now() - d.getTime()) / 1000
  if (diff < 60) return 'Live · just now'
  if (diff < 3600) return `Live · ${Math.floor(diff / 60)}m ago`
  return `Updated ${Math.floor(diff / 3600)}h ago`
}
