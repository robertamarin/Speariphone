/**
 * California Ocean Fishing Regulations — Southern Region
 * Area: Point Conception (34°27'N) to U.S.–Mexico Border
 *
 * Source: https://wildlife.ca.gov/Fishing/Ocean/Regulations/Fishing-Map/Southern
 * Data verified: 2026-04-11 (page last-updated date)
 *
 * Status is computed dynamically from today's date so the UI always reflects
 * the current season without any manual refreshes.
 */

// ---------------------------------------------------------------------------
// Data
// ---------------------------------------------------------------------------

export const SOURCE_URL =
  'https://wildlife.ca.gov/Fishing/Ocean/Regulations/Fishing-Map/Southern'

export const REGION = {
  name: 'Southern California',
  area: 'Point Conception to U.S.–Mexico Border',
  lastVerified: '2026-04-11',
}

export const ALERTS = [
  {
    id: 'domoic',
    type: 'warning',
    text: 'Domoic acid advisory: sport-harvested mussels, clams & scallops from Northern Channel Islands are unsafe to eat.',
    action: 'Call (800) 553-4133 for current status.',
  },
]

/**
 * Season window helpers.
 * Windows are [month, day] pairs (month is 1-indexed).
 * A "closedWindow" means the species is closed during that range.
 * An "openWindow" means the species is ONLY open during that range.
 * A "restriction" is an override (e.g. reduced bag limit) during a sub-range.
 */

export const SPECIES = [
  // ── Target pelagic / reef ──────────────────────────────────────────────────
  {
    id: 'white-seabass',
    name: 'White Seabass',
    scientificName: 'Atractoscion nobilis',
    emoji: '🐠',
    category: 'target',
    alwaysOpen: true,
    bagLimit: 3,
    sizeLimit: '28"',
    sizeLimitType: 'total length',
    gear: 'All legal gear',
    restrictions: [
      {
        type: 'reduced-bag',
        label: '1-fish limit',
        window: { start: [3, 15], end: [6, 15] },
        bagLimit: 1,
        note: 'Reduced to 1 fish/day south of Point Conception',
      },
    ],
  },
  {
    id: 'yellowtail',
    name: 'Yellowtail',
    scientificName: 'Seriola lalandi',
    emoji: '🐟',
    category: 'target',
    alwaysOpen: true,
    bagLimit: 10,
    sizeLimit: '24"',
    sizeLimitType: 'fork length',
    gear: 'All legal gear',
    notes: 'Up to 5 fish under 24" permitted within bag limit.',
  },
  {
    id: 'kelp-bass',
    name: 'Kelp, Barred Sand & Spotted Sand Bass',
    scientificName: 'Paralabrax spp.',
    emoji: '🐡',
    category: 'target',
    alwaysOpen: true,
    bagLimit: 5,
    bagLimitNote: 'combined; max 4 barred sand bass',
    sizeLimit: '14"',
    sizeLimitType: 'total length',
    gear: 'All legal gear',
  },
  {
    id: 'california-halibut',
    name: 'California Halibut',
    scientificName: 'Paralichthys californicus',
    emoji: '🦈',
    category: 'target',
    alwaysOpen: true,
    bagLimit: 5,
    sizeLimit: '22"',
    sizeLimitType: 'total length',
    gear: 'All legal gear',
  },
  {
    id: 'california-sheephead',
    name: 'California Sheephead',
    scientificName: 'Semicossyphus pulcher',
    emoji: '🎣',
    category: 'target',
    // Boats: Mar 1–Dec 31. Shore/divers: year-round.
    alwaysOpen: true, // year-round for divers
    bagLimit: 2,
    sizeLimit: '12"',
    sizeLimitType: 'total length',
    notes: 'Boat anglers: open Mar 1–Dec 31 only. Shore/divers: year-round.',
    restrictions: [
      {
        type: 'boat-closed',
        label: 'Boats closed',
        window: { start: [1, 1], end: [2, 28] },
        note: 'Boat fishing closed Jan 1–Feb 28. Divers/shore open year-round.',
      },
    ],
  },
  {
    id: 'ocean-salmon',
    name: 'Pacific Salmon',
    scientificName: 'Oncorhynchus spp.',
    emoji: '🐟',
    category: 'target',
    alwaysOpen: false,
    openWindow: { start: [4, 11], end: [8, 31] }, // 2026 season
    bagLimit: 2,
    sizeLimit: '24" (thru May 15) · 20" (Jun+)',
    sizeLimitType: 'total length',
    notes: 'Coho salmon prohibited year-round. No filleting aboard vessel.',
  },
  {
    id: 'rockfish',
    name: 'Rockfish, Cabezon & Greenlings',
    emoji: '🪨',
    category: 'target',
    alwaysOpen: true,
    bagLimit: 10,
    bagLimitNote: 'combined in 20-fish finfish aggregate',
    sizeLimit: 'Varies by species',
    gear: 'All legal gear',
    notes: 'See CDFW groundfish table for per-species size limits & depth rules.',
  },
  {
    id: 'scorpionfish',
    name: 'California Scorpionfish',
    scientificName: 'Scorpaena guttata',
    emoji: '🔴',
    category: 'target',
    alwaysOpen: true,
    bagLimit: 5,
    sizeLimit: 'None',
    gear: 'All legal gear',
  },
  {
    id: 'ocean-whitefish',
    name: 'Ocean Whitefish',
    scientificName: 'Caulolatilus princeps',
    emoji: '⬜',
    category: 'target',
    alwaysOpen: true,
    bagLimit: 10,
    sizeLimit: 'None',
  },
  {
    id: 'leopard-shark',
    name: 'Leopard Shark',
    scientificName: 'Triakis semifasciata',
    emoji: '🦈',
    category: 'target',
    alwaysOpen: true,
    bagLimit: 3,
    sizeLimit: '36"',
    sizeLimitType: 'total length',
  },

  // ── Invertebrates ──────────────────────────────────────────────────────────
  {
    id: 'spiny-lobster',
    name: 'Spiny Lobster',
    scientificName: 'Panulirus interruptus',
    emoji: '🦞',
    category: 'invertebrate',
    alwaysOpen: false,
    // 2026: closed until Oct 2 @ 6 pm
    closedUntilDate: '2026-10-02',
    // Typical open window: early Oct through mid-March
    openWindow: { start: [10, 2], end: [3, 19] },
    bagLimit: 7,
    sizeLimit: '3¼"',
    sizeLimitType: 'carapace length',
    notes: 'Season reopens 6 p.m. October 2, 2026. Hoop nets & hands only.',
  },
  {
    id: 'rock-crab',
    name: 'Rock Crab (Red, Yellow, Brown)',
    emoji: '🦀',
    category: 'invertebrate',
    alwaysOpen: true,
    bagLimit: 35,
    sizeLimit: '4"',
    sizeLimitType: 'carapace width',
  },
  {
    id: 'grunion',
    name: 'California Grunion',
    scientificName: 'Leuresthes tenuis',
    emoji: '🐟',
    category: 'other',
    alwaysOpen: false,
    closedWindow: { start: [4, 1], end: [6, 30] }, // closed Apr 1–Jul 1
    closedUntilDate: '2026-07-01',
    bagLimit: 'No limit',
    notes: 'Closed Apr 1–Jul 1. No equipment permitted even when open — hands only.',
  },

  // ── Prohibited ─────────────────────────────────────────────────────────────
  {
    id: 'abalone',
    name: 'Abalone',
    emoji: '🐚',
    category: 'prohibited',
    alwaysOpen: false,
    status: 'prohibited',
    bagLimit: '—',
    notes: 'Closed year-round south of San Francisco Bay.',
  },
  {
    id: 'giant-sea-bass',
    name: 'Giant Sea Bass',
    scientificName: 'Stereolepis gigas',
    emoji: '🐋',
    category: 'prohibited',
    alwaysOpen: false,
    status: 'prohibited',
    bagLimit: '—',
    notes: 'Closed year-round. Catch-and-release only — handle with care.',
  },
]

// ---------------------------------------------------------------------------
// Status computation
// ---------------------------------------------------------------------------

/** Returns true if [month, day] falls within [start, end] (wraps year-boundary). */
function inWindow(month, day, start, end) {
  const d = month * 100 + day
  const s = start[0] * 100 + start[1]
  const e = end[0] * 100 + end[1]
  if (s <= e) return d >= s && d <= e
  // Wraps year-end: e.g. Oct–Mar
  return d >= s || d <= e
}

/** Days between two Date objects (ceil). */
function daysUntil(target, from = new Date()) {
  return Math.ceil((target - from) / 86_400_000)
}

/** Next calendar occurrence of [month, day] on or after `from`. */
function nextOccurrence(month, day, from = new Date()) {
  const candidate = new Date(from.getFullYear(), month - 1, day)
  if (candidate < from) candidate.setFullYear(candidate.getFullYear() + 1)
  return candidate
}

/** Format a Date as "Mon D, YYYY". */
export function fmtDate(d) {
  return d.toLocaleDateString('en-US', { month: 'short', day: 'numeric', year: 'numeric' })
}

/**
 * Compute the live status for a species entry.
 *
 * Returns an object like:
 *   { type: 'open' | 'restricted' | 'closing-soon' | 'closed' | 'prohibited',
 *     label: string,
 *     bagLimit: string|number,        // effective bag limit right now
 *     detail: string | null,          // one-line explanation
 *     countdownDays: number | null,   // days until next state change
 *     countdownLabel: string | null } // what happens on that day
 */
export function getSpeciesStatus(species, today = new Date()) {
  // Hard-coded prohibited
  if (species.status === 'prohibited' || species.category === 'prohibited') {
    return {
      type: 'prohibited',
      label: 'PROHIBITED',
      bagLimit: '—',
      detail: species.notes || 'Closed year-round.',
      countdownDays: null,
      countdownLabel: null,
    }
  }

  const month = today.getMonth() + 1
  const day = today.getDate()

  // Check explicit closedUntilDate (e.g. spiny lobster off-season)
  if (species.closedUntilDate) {
    const reopens = new Date(species.closedUntilDate + 'T00:00:00')
    if (today < reopens) {
      const days = daysUntil(reopens, today)
      return {
        type: 'closed',
        label: 'CLOSED',
        bagLimit: species.bagLimit,
        detail: species.notes || null,
        countdownDays: days,
        countdownLabel: `Opens ${fmtDate(reopens)}`,
      }
    }
  }

  // Check explicit closedWindow (e.g. grunion)
  if (!species.alwaysOpen && species.closedWindow) {
    const { start, end } = species.closedWindow
    if (inWindow(month, day, start, end)) {
      const reopensDate = nextOccurrence(end[0], end[1] + 1, today) // day after end
      const reopensDate2 = new Date(species.closedUntilDate + 'T00:00:00')
      const reopens = species.closedUntilDate ? reopensDate2 : reopensDate
      const days = daysUntil(reopens, today)
      return {
        type: 'closed',
        label: 'CLOSED',
        bagLimit: species.bagLimit,
        detail: species.notes || null,
        countdownDays: days,
        countdownLabel: `Opens ${fmtDate(reopens)}`,
      }
    }
  }

  // Not year-round — check openWindow
  if (!species.alwaysOpen && species.openWindow) {
    const { start, end } = species.openWindow
    const open = inWindow(month, day, start, end)
    if (!open) {
      const nextOpen = nextOccurrence(start[0], start[1], today)
      const days = daysUntil(nextOpen, today)
      return {
        type: 'closed',
        label: 'CLOSED',
        bagLimit: species.bagLimit,
        detail: species.notes || null,
        countdownDays: days,
        countdownLabel: `Opens ${fmtDate(nextOpen)}`,
      }
    }
    // In season — check if closing soon (within 14 days)
    const nextClose = nextOccurrence(end[0], end[1], today)
    const days = daysUntil(nextClose, today)
    if (days <= 14) {
      return {
        type: 'closing-soon',
        label: 'OPEN',
        bagLimit: species.bagLimit,
        detail: species.notes || null,
        countdownDays: days,
        countdownLabel: `Closes ${fmtDate(nextClose)}`,
      }
    }
    return {
      type: 'open',
      label: 'OPEN',
      bagLimit: species.bagLimit,
      detail: species.notes || null,
      countdownDays: days,
      countdownLabel: `Closes ${fmtDate(nextClose)}`,
    }
  }

  // Year-round — check restrictions (e.g. reduced bag).
  // CDFW considers these species OPEN year-round; a reduced bag limit does
  // not close the season. Label as OPEN so users don't read it as closed,
  // but keep the 'restricted' type so the UI surfaces the reduced bag.
  if (species.restrictions) {
    for (const r of species.restrictions) {
      if (r.window && inWindow(month, day, r.window.start, r.window.end)) {
        const windowEnd = nextOccurrence(r.window.end[0], r.window.end[1], today)
        const days = daysUntil(windowEnd, today)
        return {
          type: 'restricted',
          label: 'OPEN',
          bagLimit: r.bagLimit ?? species.bagLimit,
          detail: r.note || null,
          countdownDays: days,
          countdownLabel: `Full bag (${species.bagLimit}) returns ${fmtDate(windowEnd)}`,
        }
      }
    }
  }

  return {
    type: 'open',
    label: 'OPEN',
    bagLimit: species.bagLimit,
    detail: species.notes || null,
    countdownDays: null,
    countdownLabel: null,
  }
}

/** Get all species with their live statuses, sorted for display. */
export function getRegulationsWithStatus(today = new Date()) {
  const ORDER = { open: 0, restricted: 1, 'closing-soon': 2, closed: 3, prohibited: 4 }
  return SPECIES
    .map(s => ({ ...s, liveStatus: getSpeciesStatus(s, today) }))
    .sort((a, b) => (ORDER[a.liveStatus.type] ?? 5) - (ORDER[b.liveStatus.type] ?? 5))
}
