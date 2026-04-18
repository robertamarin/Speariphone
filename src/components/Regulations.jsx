import { useState, useMemo } from 'react'
import {
  getRegulationsWithStatus,
  ALERTS,
  REGION,
  SOURCE_URL,
  fmtDate,
} from '../data/regulations'
import './Regulations.css'

const CATEGORY_LABELS = {
  target: 'Target Species',
  invertebrate: 'Invertebrate',
  other: 'Other',
  prohibited: 'Prohibited',
}

const STATUS_COLORS = {
  open: 'reg-open',
  restricted: 'reg-restricted',
  'closing-soon': 'reg-closing',
  closed: 'reg-closed',
  prohibited: 'reg-prohibited',
}

const STATUS_DOT = {
  open: '●',
  restricted: '◐',
  'closing-soon': '◑',
  closed: '○',
  prohibited: '⊘',
}

export default function Regulations() {
  const [filter, setFilter] = useState('all')
  const [expanded, setExpanded] = useState(null)
  const today = useMemo(() => new Date(), [])

  const allSpecies = useMemo(() => getRegulationsWithStatus(today), [today])

  const filtered = useMemo(() => {
    if (filter === 'open') return allSpecies.filter(s => ['open', 'restricted', 'closing-soon'].includes(s.liveStatus.type))
    if (filter === 'closed') return allSpecies.filter(s => ['closed', 'prohibited'].includes(s.liveStatus.type))
    return allSpecies
  }, [allSpecies, filter])

  const counts = useMemo(() => ({
    open: allSpecies.filter(s => s.liveStatus.type === 'open').length,
    restricted: allSpecies.filter(s => s.liveStatus.type === 'restricted').length,
    closingSoon: allSpecies.filter(s => s.liveStatus.type === 'closing-soon').length,
    closed: allSpecies.filter(s => s.liveStatus.type === 'closed').length,
    prohibited: allSpecies.filter(s => s.liveStatus.type === 'prohibited').length,
  }), [allSpecies])

  // Species with imminent changes (coming up within 60 days)
  const upcoming = useMemo(() =>
    allSpecies.filter(s =>
      s.liveStatus.countdownDays != null &&
      s.liveStatus.countdownDays <= 60 &&
      ['closed', 'restricted'].includes(s.liveStatus.type)
    ).sort((a, b) => a.liveStatus.countdownDays - b.liveStatus.countdownDays),
  [allSpecies])

  return (
    <section className="regs-section glass-card">
      {/* ── Header ─────────────────────────────────────────────────── */}
      <div className="regs-header">
        <div className="regs-header-left">
          <h2 className="section-title">
            <span className="title-icon">📋</span>
            Fishing Regulations
          </h2>
          <span className="section-subtitle">{REGION.area}</span>
        </div>
        <div className="regs-header-right">
          <span className="regs-verified">
            Verified {fmtDate(new Date(REGION.lastVerified + 'T00:00:00'))}
          </span>
          <a
            className="regs-source-btn"
            href={SOURCE_URL}
            target="_blank"
            rel="noreferrer"
          >
            Live Source ↗
          </a>
        </div>
      </div>

      {/* ── Alerts ─────────────────────────────────────────────────── */}
      {ALERTS.map(alert => (
        <div key={alert.id} className={`regs-alert regs-alert-${alert.type}`}>
          <span className="regs-alert-icon">⚠️</span>
          <div>
            <span className="regs-alert-text">{alert.text}</span>
            {alert.action && <span className="regs-alert-action"> {alert.action}</span>}
          </div>
        </div>
      ))}

      {/* ── Summary bar ────────────────────────────────────────────── */}
      <div className="regs-summary">
        <div className="regs-stat regs-stat-open">
          <span className="regs-stat-num">{counts.open}</span>
          <span className="regs-stat-label">Open</span>
        </div>
        {counts.restricted > 0 && (
          <div className="regs-stat regs-stat-restricted">
            <span className="regs-stat-num">{counts.restricted}</span>
            <span className="regs-stat-label">Limited</span>
          </div>
        )}
        {counts.closingSoon > 0 && (
          <div className="regs-stat regs-stat-closing">
            <span className="regs-stat-num">{counts.closingSoon}</span>
            <span className="regs-stat-label">Closing Soon</span>
          </div>
        )}
        <div className="regs-stat regs-stat-closed">
          <span className="regs-stat-num">{counts.closed}</span>
          <span className="regs-stat-label">Closed</span>
        </div>
        <div className="regs-stat regs-stat-prohibited">
          <span className="regs-stat-num">{counts.prohibited}</span>
          <span className="regs-stat-label">Prohibited</span>
        </div>
      </div>

      {/* ── Coming Up panel ────────────────────────────────────────── */}
      {upcoming.length > 0 && (
        <div className="regs-upcoming">
          <div className="regs-upcoming-title">
            <span>📅</span> Season Changes Within 60 Days
          </div>
          <div className="regs-upcoming-list">
            {upcoming.map(s => (
              <div key={s.id} className={`regs-upcoming-chip ${STATUS_COLORS[s.liveStatus.type]}`}>
                <span className="regs-upcoming-emoji">{s.emoji}</span>
                <div className="regs-upcoming-body">
                  <span className="regs-upcoming-name">{s.name}</span>
                  <span className="regs-upcoming-when">{s.liveStatus.countdownLabel}</span>
                </div>
                <span className="regs-upcoming-days">
                  {s.liveStatus.countdownDays}d
                </span>
              </div>
            ))}
          </div>
        </div>
      )}

      {/* ── Filter tabs ────────────────────────────────────────────── */}
      <div className="regs-filters">
        {['all', 'open', 'closed'].map(f => (
          <button
            key={f}
            className={`regs-filter-btn ${filter === f ? 'active' : ''}`}
            onClick={() => setFilter(f)}
          >
            {f === 'all' ? `All (${allSpecies.length})` : f === 'open' ? `Open (${counts.open + counts.restricted + counts.closingSoon})` : `Closed / Prohibited (${counts.closed + counts.prohibited})`}
          </button>
        ))}
      </div>

      {/* ── Species grid ───────────────────────────────────────────── */}
      <div className="regs-grid">
        {filtered.map(s => {
          const st = s.liveStatus
          const isExpanded = expanded === s.id
          return (
            <button
              key={s.id}
              className={`regs-card ${STATUS_COLORS[st.type]} ${isExpanded ? 'expanded' : ''}`}
              onClick={() => setExpanded(isExpanded ? null : s.id)}
            >
              {/* Top row */}
              <div className="regs-card-top">
                <span className="regs-card-emoji">{s.emoji}</span>
                <div className="regs-card-name-block">
                  <span className="regs-card-name">{s.name}</span>
                  {s.scientificName && (
                    <span className="regs-card-sci">{s.scientificName}</span>
                  )}
                </div>
                <div className="regs-card-badge-wrap">
                  <span className={`regs-badge ${STATUS_COLORS[st.type]}`}>
                    <span className="regs-badge-dot">{STATUS_DOT[st.type]}</span>
                    {st.label}
                  </span>
                  {st.countdownDays != null && st.type !== 'open' && (
                    <span className="regs-countdown">
                      {st.countdownDays}d
                    </span>
                  )}
                </div>
              </div>

              {/* Limits row */}
              <div className="regs-card-limits">
                <div className="regs-limit">
                  <span className="regs-limit-icon">🎯</span>
                  <span className="regs-limit-label">Bag</span>
                  <span className="regs-limit-val">
                    {st.bagLimit ?? s.bagLimit}
                    {s.bagLimitNote && <span className="regs-limit-note"> {s.bagLimitNote}</span>}
                  </span>
                </div>
                {s.sizeLimit && (
                  <div className="regs-limit">
                    <span className="regs-limit-icon">📏</span>
                    <span className="regs-limit-label">Min Size</span>
                    <span className="regs-limit-val">
                      {s.sizeLimit}
                      {s.sizeLimitType && <span className="regs-limit-note"> {s.sizeLimitType}</span>}
                    </span>
                  </div>
                )}
                {s.category && (
                  <div className="regs-limit">
                    <span className="regs-limit-icon">🏷️</span>
                    <span className="regs-limit-label">Type</span>
                    <span className="regs-limit-val">{CATEGORY_LABELS[s.category] || s.category}</span>
                  </div>
                )}
              </div>

              {/* Countdown / season label */}
              {st.countdownLabel && (
                <div className={`regs-card-countdown ${STATUS_COLORS[st.type]}`}>
                  {st.countdownLabel}
                  {st.countdownDays != null && (
                    <span className="regs-countdown-bar-wrap">
                      <span
                        className="regs-countdown-bar"
                        style={{ '--pct': `${Math.min(100, (1 - st.countdownDays / 180) * 100)}%` }}
                      />
                    </span>
                  )}
                </div>
              )}

              {/* Expanded detail */}
              {isExpanded && (st.detail || s.gear) && (
                <div className="regs-card-detail">
                  {st.detail && <p>{st.detail}</p>}
                  {s.gear && s.gear !== 'All legal gear' && (
                    <p><strong>Gear:</strong> {s.gear}</p>
                  )}
                </div>
              )}

              <span className="regs-card-chevron">{isExpanded ? '▲' : '▾'}</span>
            </button>
          )
        })}
      </div>

      {/* ── Footer ─────────────────────────────────────────────────── */}
      <div className="regs-footer">
        <span>
          Always verify with the{' '}
          <a href={SOURCE_URL} target="_blank" rel="noreferrer">
            official CDFW regulations
          </a>{' '}
          before fishing. MPAs may impose additional restrictions.
        </span>
      </div>
    </section>
  )
}
