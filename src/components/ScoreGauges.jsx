import './ScoreGauges.css'

function GaugeRing({ score, maxScore = 10, size = 180, strokeWidth = 11, color, label, sublabel, sublabelLg, loading, accent }) {
  const radius = (size - strokeWidth) / 2
  const circumference = 2 * Math.PI * radius
  const progress = score != null ? (score / maxScore) * circumference : 0
  const offset = circumference - progress

  const colorClass = color ?? 'fair'

  return (
    <div className={`gauge gauge-${colorClass} ${accent ? 'gauge-accent' : ''}`}>
      <div className="gauge-ring-wrap" style={{ width: size, height: size }}>
        {/* outer halo */}
        <div className="gauge-halo" />

        <svg width={size} height={size} className="gauge-svg" viewBox={`0 0 ${size} ${size}`}>
          <defs>
            <linearGradient id={`grad-${colorClass}-${size}`} x1="0%" y1="0%" x2="100%" y2="100%">
              <stop offset="0%" stopColor={`var(--${colorClass})`} stopOpacity="1" />
              <stop offset="100%" stopColor={`var(--${colorClass})`} stopOpacity="0.55" />
            </linearGradient>
            <filter id={`glow-${colorClass}-${size}`}>
              <feGaussianBlur stdDeviation="3" result="blur" />
              <feMerge>
                <feMergeNode in="blur" />
                <feMergeNode in="SourceGraphic" />
              </feMerge>
            </filter>
          </defs>

          {/* base track */}
          <circle
            cx={size / 2}
            cy={size / 2}
            r={radius}
            fill="none"
            stroke="rgba(255, 255, 255, 0.06)"
            strokeWidth={strokeWidth}
          />

          {/* tick marks */}
          {Array.from({ length: 10 }).map((_, i) => {
            const angle = (i / 10) * 360 - 90
            const rad = (angle * Math.PI) / 180
            const inner = radius - strokeWidth / 2 - 4
            const outer = radius - strokeWidth / 2 - 1
            const cx = size / 2
            const cy = size / 2
            return (
              <line
                key={i}
                x1={cx + Math.cos(rad) * inner}
                y1={cy + Math.sin(rad) * inner}
                x2={cx + Math.cos(rad) * outer}
                y2={cy + Math.sin(rad) * outer}
                stroke="rgba(255, 255, 255, 0.12)"
                strokeWidth="1.5"
              />
            )
          })}

          {!loading && score != null && (
            <circle
              cx={size / 2}
              cy={size / 2}
              r={radius}
              fill="none"
              stroke={`url(#grad-${colorClass}-${size})`}
              strokeWidth={strokeWidth}
              strokeDasharray={circumference}
              strokeDashoffset={offset}
              strokeLinecap="round"
              transform={`rotate(-90 ${size / 2} ${size / 2})`}
              className="gauge-progress"
              filter={`url(#glow-${colorClass}-${size})`}
            />
          )}
        </svg>

        <div className="gauge-value">
          {loading ? (
            <span className="gauge-loading">···</span>
          ) : (
            <>
              <span className="gauge-number">{score != null ? score.toFixed(1) : '--'}</span>
              <span className="gauge-max">/{maxScore}</span>
            </>
          )}
        </div>
      </div>
      <div className="gauge-label">{label}</div>
      {sublabel && (
        <div className="gauge-sublabel">
          {sublabelLg && <span className="sublabel-lg">{sublabelLg}</span>}
          <span className="sublabel-rating">{sublabel}</span>
        </div>
      )}
    </div>
  )
}

const CONFIDENCE_META = {
  high:   { label: 'HIGH CONFIDENCE', cls: 'conf-high' },
  medium: { label: 'MEDIUM CONFIDENCE', cls: 'conf-med' },
  low:    { label: 'LOW CONFIDENCE', cls: 'conf-low' },
}

export default function ScoreGauges({ scores, loading, selectedSpecies }) {
  const source = scores?.visibilitySource
  const isLive = source === 'pier' || source === 'buoy' || source === 'scripps'
  const conf = CONFIDENCE_META[scores?.visibilityConfidence] || CONFIDENCE_META.low

  return (
    <section className="score-gauges-wrap">
      <div className="score-gauges">
        <GaugeRing
          score={scores?.fish}
          color={scores?.fishRating?.color}
          label={`${selectedSpecies?.icon || '🐟'}  Fish Probability`}
          sublabel={scores?.fishRating?.label}
          loading={loading}
          size={170}
          strokeWidth={10}
        />
        <GaugeRing
          score={scores?.visibility}
          color={scores?.visibilityRating?.color}
          label="Underwater Visibility"
          sublabelLg={scores?.visibilityFeet?.label}
          sublabel={scores?.visibilityRating?.label}
          loading={loading}
          size={210}
          strokeWidth={13}
          accent
        />
        <GaugeRing
          score={scores?.opportunity}
          color={scores?.opportunityRating?.color}
          label="Spearfishing Score"
          sublabel={scores?.opportunityRating?.label}
          loading={loading}
          size={170}
          strokeWidth={10}
        />
      </div>
      {scores && !loading && (
        <div className="vis-meta">
          <span className={`vis-confidence ${conf.cls}`}>{conf.label}</span>
          {scores.visibilityDetail && (
            <div className={`vis-source ${isLive ? 'vis-live' : 'vis-inferred'}`}>
              <span className="vis-dot" /> {scores.visibilityDetail}
            </div>
          )}
        </div>
      )}
    </section>
  )
}
