import { useState, useMemo } from 'react'
import CAMERAS, { CAMERA_REGIONS } from '../data/cameras'
import './Cameras.css'

function CamCard({ cam, hero }) {
  const host = (() => { try { return new URL(cam.url).hostname.replace('www.', '') } catch { return '' } })()
  const provider = (cam.provider || '').toLowerCase()
  const accent = provider.includes('surfline') ? 'surfline'
               : provider.includes('hdontap') ? 'hdontap'
               : provider.includes('explore') ? 'explore'
               : provider.includes('aquarium') ? 'aquarium'
               : provider.includes('coolab') || provider.includes('ucsd') ? 'scripps'
               : 'default'
  return (
    <a
      className={`cam-card cam-${accent} ${hero ? 'cam-hero' : ''}`}
      href={cam.url}
      target="_blank"
      rel="noreferrer"
    >
      <div className="cam-thumb">
        <div className="cam-pulse">
          <span className="pulse-dot"></span>
          <span>LIVE</span>
        </div>
        <div className="cam-icon">{hero ? '🌊' : '📷'}</div>
        <div className="cam-region-badge">{cam.region}</div>
      </div>
      <div className="cam-meta">
        <div className="cam-name">{cam.name}</div>
        <div className="cam-host">{cam.provider || host}</div>
        {hero && cam.description && <div className="cam-desc">{cam.description}</div>}
      </div>
      <div className="cam-arrow">↗</div>
    </a>
  )
}

export default function Cameras() {
  const [open, setOpen] = useState(false)
  const [region, setRegion] = useState('All')

  const featured = useMemo(() => CAMERAS.filter(c => c.featured), [])
  const rest = useMemo(() => CAMERAS.filter(c => !c.featured), [])

  const filtered = useMemo(() => {
    if (region === 'All') return rest
    return rest.filter(c => c.region === region)
  }, [region, rest])

  const regions = ['All', ...CAMERA_REGIONS.filter(r => r !== 'All' && r !== 'Featured')]

  return (
    <section className="cameras-section glass-card">
      <div className="section-header">
        <div>
          <h2 className="section-title">
            <span className="title-icon">📹</span> Live Cameras
          </h2>
          <span className="section-subtitle">Ground-truth visuals — Scripps underwater + {rest.length} surf cams</span>
        </div>
        <button
          className="cam-expand-btn"
          onClick={() => setOpen(o => !o)}
          aria-expanded={open}
        >
          {open ? 'Hide' : 'Browse'} surf cams
          <span className={`chev ${open ? 'chev-up' : ''}`}>▾</span>
        </button>
      </div>

      {/* Always-visible featured underwater / kelp cams */}
      <div className="cameras-featured">
        {featured.map((cam, i) => (
          <CamCard key={i} cam={cam} hero />
        ))}
      </div>

      {/* Collapsible grid of regional surf cams */}
      {open && (
        <>
          <div className="cam-region-tabs">
            {regions.map(r => (
              <button
                key={r}
                className={`region-tab ${region === r ? 'active' : ''}`}
                onClick={() => setRegion(r)}
              >
                {r}
              </button>
            ))}
          </div>
          <div className="cameras-grid">
            {filtered.map((cam, i) => (
              <CamCard key={i} cam={cam} />
            ))}
          </div>
        </>
      )}
    </section>
  )
}
