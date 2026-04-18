import './Resources.css'

const RESOURCES = [
  {
    icon: '🤿',
    name: 'JustGetWet · Dive Reports & Conditions',
    desc: 'Crowd-sourced diver visibility reports and recent conditions across SoCal.',
    url: 'https://justgetwet.com/blogs/dive-reports-and-conditions',
    tag: 'Diver Reports',
    accent: 'blue',
  },
  {
    icon: '🎣',
    name: 'San Diego Fish Reports',
    desc: 'Daily dock totals from SD charter fleets — bluefin, yellowtail, WSB counts.',
    url: 'https://www.sandiegofishreports.com/dock_totals/boats.php',
    tag: 'Dock Totals',
    accent: 'gold',
  },
  {
    icon: '📊',
    name: 'SoCal Fish Reports',
    desc: 'Region-wide charter dock totals for Orange, LA, SB, Ventura counties.',
    url: 'https://socalfishreports.com/dock_totals/boats.php',
    tag: 'Dock Totals',
    accent: 'gold',
  },
]

export default function Resources() {
  return (
    <section className="resources-section glass-card">
      <div className="section-header">
        <div>
          <h2 className="section-title">
            <span className="title-icon">📚</span> Reports & Dive Logs
          </h2>
          <span className="section-subtitle">External sources — diver reports, charter dock totals</span>
        </div>
      </div>
      <div className="resources-grid">
        {RESOURCES.map((r, i) => (
          <a
            key={i}
            className={`resource-card res-${r.accent}`}
            href={r.url}
            target="_blank"
            rel="noreferrer"
          >
            <div className="res-icon">{r.icon}</div>
            <div className="res-body">
              <div className="res-head">
                <span className="res-name">{r.name}</span>
                <span className="res-tag">{r.tag}</span>
              </div>
              <div className="res-desc">{r.desc}</div>
              <div className="res-host">{new URL(r.url).hostname.replace('www.', '')}</div>
            </div>
            <div className="res-arrow">↗</div>
          </a>
        ))}
      </div>
    </section>
  )
}
