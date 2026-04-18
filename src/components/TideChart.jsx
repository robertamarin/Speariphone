import { useMemo } from 'react'
import './TideChart.css'

export default function TideChart({ predictions, hiLo, currentHeight }) {
  const chartData = useMemo(() => {
    if (!predictions || predictions.length === 0) return null

    const now = new Date()
    const dayStart = new Date(now)
    dayStart.setHours(0, 0, 0, 0)
    const dayEnd = new Date(dayStart.getTime() + 48 * 3600000)

    const filtered = predictions.filter(p =>
      p.time >= dayStart && p.time <= dayEnd
    )

    if (filtered.length === 0) return null

    const heights = filtered.map(p => p.height)
    const minH = Math.min(...heights)
    const maxH = Math.max(...heights)
    const range = maxH - minH || 1

    // Build SVG path
    const width = 800
    const height = 120
    const padY = 10

    const points = filtered.map((p, i) => {
      const x = (i / (filtered.length - 1)) * width
      const y = padY + (1 - (p.height - minH) / range) * (height - 2 * padY)
      return { x, y, time: p.time, height: p.height }
    })

    const pathD = points.map((p, i) =>
      i === 0 ? `M ${p.x} ${p.y}` : `L ${p.x} ${p.y}`
    ).join(' ')

    // Current time marker
    const nowX = ((now - dayStart) / (dayEnd - dayStart)) * width
    const nowIdx = Math.floor((now - dayStart) / (dayEnd - dayStart) * filtered.length)
    const nowY = nowIdx >= 0 && nowIdx < points.length ? points[nowIdx]?.y : null

    // Hi/Lo labels
    const events = (hiLo || [])
      .filter(e => e.time >= dayStart && e.time <= dayEnd)
      .map(e => {
        const ex = ((e.time - dayStart) / (dayEnd - dayStart)) * width
        const ey = padY + (1 - (e.height - minH) / range) * (height - 2 * padY)
        return { ...e, x: ex, y: ey }
      })

    return { points, pathD, width, height, minH, maxH, nowX, nowY, events }
  }, [predictions, hiLo])

  if (!chartData) {
    return (
      <section className="tide-chart card">
        <h3 className="tide-chart-title">Tide Chart</h3>
        <div className="tide-chart-empty">No tide data available</div>
      </section>
    )
  }

  const { pathD, width, height, minH, maxH, nowX, nowY, events } = chartData

  return (
    <section className="tide-chart card fade-in">
      <div className="tide-chart-header">
        <h3 className="tide-chart-title">Tide Chart (48h)</h3>
        <div className="tide-range">
          <span className="tide-lo">Lo: {minH.toFixed(1)} ft</span>
          <span className="tide-hi">Hi: {maxH.toFixed(1)} ft</span>
          {currentHeight != null && (
            <span className="tide-now">Now: {currentHeight.toFixed(1)} ft</span>
          )}
        </div>
      </div>

      <div className="tide-chart-svg-wrap">
        <svg viewBox={`0 0 ${width} ${height}`} preserveAspectRatio="none" className="tide-svg">
          {/* Fill under curve */}
          <path
            d={`${pathD} L ${width} ${height} L 0 ${height} Z`}
            fill="url(#tideGradient)"
          />
          {/* Curve line */}
          <path d={pathD} fill="none" stroke="var(--accent)" strokeWidth="2" />

          {/* Current time line */}
          {nowX != null && (
            <line x1={nowX} y1={0} x2={nowX} y2={height} stroke="var(--excellent)" strokeWidth="1.5" strokeDasharray="4 2" />
          )}
          {nowY != null && (
            <circle cx={nowX} cy={nowY} r="4" fill="var(--excellent)" />
          )}

          {/* Hi/Lo markers */}
          {events.map((e, i) => (
            <g key={i}>
              <circle cx={e.x} cy={e.y} r="3" fill={e.type === 'H' ? 'var(--accent)' : 'var(--fair)'} />
              <text
                x={e.x}
                y={e.type === 'H' ? e.y - 8 : e.y + 14}
                textAnchor="middle"
                fontSize="9"
                fill="var(--text-secondary)"
              >
                {e.type === 'H' ? 'H' : 'L'} {e.height.toFixed(1)}ft
              </text>
              <text
                x={e.x}
                y={e.type === 'H' ? e.y - 18 : e.y + 24}
                textAnchor="middle"
                fontSize="8"
                fill="var(--text-muted)"
              >
                {e.time.toLocaleTimeString([], { hour: 'numeric', minute: '2-digit' })}
              </text>
            </g>
          ))}

          <defs>
            <linearGradient id="tideGradient" x1="0" y1="0" x2="0" y2="1">
              <stop offset="0%" stopColor="var(--accent)" stopOpacity="0.2" />
              <stop offset="100%" stopColor="var(--accent)" stopOpacity="0.02" />
            </linearGradient>
          </defs>
        </svg>
      </div>
    </section>
  )
}
