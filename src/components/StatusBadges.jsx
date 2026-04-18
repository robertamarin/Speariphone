import './StatusBadges.css'

export default function StatusBadges({ conditions, lastUpdated, site }) {
  const c = conditions

  const timeSince = lastUpdated
    ? Math.round((Date.now() - lastUpdated.getTime()) / 60000)
    : null

  return (
    <div className="status-badges">
      {c?.moon && (
        <span className="badge badge-moon">
          {c.moon.icon} {c.moon.name}
        </span>
      )}
      {c?.tideTrend && c.tideTrend !== 'unknown' && (
        <span className={`badge ${c.tideTrend === 'incoming' ? 'badge-good' : 'badge-fair'}`}>
          {c.tideTrend === 'incoming' ? '↑' : '↓'} Tide {c.tideTrend}
        </span>
      )}
      {c?.pressure?.pressure && (
        <span className="badge badge-pressure">
          {c.pressure.pressure > 1020 ? '↑' : c.pressure.pressure < 1010 ? '↓' : '→'} {c.pressure.pressure.toFixed(0)} mb
        </span>
      )}
      {site && (
        <span className="badge badge-site">
          {site.structure.includes('kelp') ? '🌿' : '🪨'} {site.structure.join(' + ')}
        </span>
      )}
      {lastUpdated && (
        <span className={`badge ${timeSince < 5 ? 'badge-fresh' : 'badge-stale'}`}>
          {timeSince < 1 ? 'Just updated' : `Updated ${timeSince}m ago`}
        </span>
      )}
    </div>
  )
}
