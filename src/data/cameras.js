// Flat catalog of California dive/surf live cameras.
// Pulled from spearfactor.com reference. Not location-filtered — user picks.

const CAMERAS = [
  // ----- FEATURED -----
  { name: 'Scripps Pier Underwater (PIERVIZ)', region: 'Featured', provider: 'UCSD COOLab', url: 'https://coollab.ucsd.edu/pierviz/', featured: true, description: 'Live underwater camera + visibility sensors at Scripps Pier — the ground truth for SD dive conditions.' },
  // ----- SAN DIEGO -----
  { name: 'Windansea',          region: 'San Diego', provider: 'Surfline',  url: 'https://www.surfline.com/surf-report/windansea/5842041f4e65fad6a770883c' },
  { name: 'Bird Rock',          region: 'San Diego', provider: 'Surfline',  url: 'https://www.surfline.com/surf-report/birdrock/5842041f4e65fad6a770883a' },
  { name: 'La Jolla Shores',    region: 'San Diego', provider: 'HDOnTap',   url: 'https://hdontap.com/stream/532541/la-jolla-shores-live-surf-cam/' },
  { name: 'Pacific Beach',      region: 'San Diego', provider: 'Surfline',  url: 'https://www.surfline.com/surf-report/pacific-beach/5842041f4e65fad6a7708841' },
  { name: 'Sunset Cliffs',      region: 'San Diego', provider: 'Surfline',  url: 'https://www.surfline.com/surf-report/sunset-cliffs/5842041f4e65fad6a7708840' },
  { name: 'Del Mar Beach North',region: 'San Diego', provider: 'HDOnTap',   url: 'https://hdontap.com/stream/199841/del-mar-beach-north-live-webcam/' },
  { name: 'Del Mar',            region: 'San Diego', provider: 'Surfline',  url: 'https://www.surfline.com/surf-report/del-mar/5842041f4e65fad6a77088af' },
  { name: "Swami's",            region: 'San Diego', provider: 'Surfline',  url: 'https://www.surfline.com/surf-report/swami-s/5842041f4e65fad6a77088b4' },
  { name: 'Carlsbad',           region: 'San Diego', provider: 'HDOnTap',   url: 'https://hdontap.com/stream/155380/carlsbad-beach-surf-live-webcam/' },
  { name: 'Oceanside Pier',     region: 'San Diego', provider: 'Surfline',  url: 'https://www.surfline.com/surf-report/oceanside-pier/5842041f4e65fad6a7708835' },
  { name: 'Oceanside Harbor',   region: 'San Diego', provider: 'Surfline',  url: 'https://www.surfline.com/surf-report/oceanside-harbor/5842041f4e65fad6a7708832' },
  { name: 'Imperial Beach Pier',region: 'San Diego', provider: 'Surfline',  url: 'https://www.surfline.com/surf-report/imperial-beach-pier/5842041f4e65fad6a7708844' },
  { name: 'Coronado Beach',     region: 'San Diego', provider: 'Surfline',  url: 'https://www.surfline.com/surf-report/coronado-beach/5842041f4e65fad6a77088ce' },
  { name: 'Hotel Del Coronado', region: 'San Diego', provider: 'HDOnTap',   url: 'https://hdontap.com/stream/964952/hotel-del-coronado-4k-roaming-live-cam/' },

  // ----- ORANGE COUNTY -----
  { name: 'Salt Creek',         region: 'Orange',    provider: 'Surfline',  url: 'https://www.surfline.com/surf-report/salt-creek/5842041f4e65fad6a7708828' },
  { name: 'Doheny State Beach', region: 'Orange',    provider: 'Surfline',  url: 'https://www.surfline.com/surf-report/doheny-state-beach/5842041f4e65fad6a7708827' },
  { name: 'Brooks Street',      region: 'Orange',    provider: 'Surfline',  url: 'https://www.surfline.com/surf-report/brooks-street/5842041f4e65fad6a770882a' },
  { name: 'Crystal Cove',       region: 'Orange',    provider: 'Surfline',  url: 'https://www.surfline.com/surf-report/crystal-cove/5842041f4e65fad6a7708829' },
  { name: 'Newport Point',      region: 'Orange',    provider: 'Surfline',  url: 'https://www.surfline.com/surf-report/newport-point/5842041f4e65fad6a77088f2' },
  { name: 'The Wedge',          region: 'Orange',    provider: 'Surfline',  url: 'https://www.surfline.com/surf-report/the-wedge/5842041f4e65fad6a770882b' },
  { name: 'HB Pier North',      region: 'Orange',    provider: 'Surfline',  url: 'https://www.surfline.com/surf-report/hb-pier-northside-southern-california_4223/' },
  { name: 'HB Pier South',      region: 'Orange',    provider: 'Surfline',  url: 'https://www.surfline.com/surf-report/huntington-beach-pier-southside/5842041f4e65fad6a77088ed' },
  { name: 'C Street',           region: 'Orange',    provider: 'Surfline',  url: 'https://www.surfline.com/surf-report/c-st-/5842041f4e65fad6a7708828' },

  // ----- LA / VENTURA / SB -----
  { name: 'Redondo Breakwater', region: 'LA',        provider: 'Surfline',  url: 'https://www.surfline.com/surf-report/redondo-breakwater/5842041f4e65fad6a7708921' },
  { name: 'El Porto',           region: 'LA',        provider: 'Surfline',  url: 'https://www.surfline.com/surf-report/el-porto/5842041f4e65fad6a7708906' },
  { name: 'Santa Monica Beach', region: 'LA',        provider: 'explore.org', url: 'https://explore.org/livecams/santa-monica-beach/santa-monica-beach-cam' },
  { name: 'Malibu First Point', region: 'LA',        provider: 'Surfline',  url: 'https://www.surfline.com/surf-report/malibu-first-point/584204214e65fad6a7709b9f' },
  { name: 'Zuma Beach',         region: 'LA',        provider: 'Surfline',  url: 'https://www.surfline.com/surf-report/zuma-beach/5afb6566bb6fd9001a250fbb' },
  { name: 'Leo Carrillo',       region: 'LA',        provider: 'Surfline',  url: 'https://www.surfline.com/surf-report/leo-carrillo/5842041f4e65fad6a770893f' },
  { name: 'Ventura Point',      region: 'Ventura',   provider: 'Surfline',  url: 'https://www.surfline.com/surf-report/ventura-point/584204204e65fad6a77096b1' },
  { name: 'Anacapa Island Cove',region: 'Ventura',   provider: 'explore.org', url: 'https://explore.org/livecams/oceans/channel-islands-national-park-anacapa-island-cove' },
  { name: 'El Capitan',         region: 'Santa Barbara', provider: 'Surfline', url: 'https://www.surfline.com/surf-report/el-capitan/5842041f4e65fad6a7708968' },
  { name: 'Leadbetter Point',   region: 'Santa Barbara', provider: 'Surfline', url: 'https://www.surfline.com/surf-report/leadbetter-point/5842041f4e65fad6a7708960' },

  // ----- CENTRAL / NORTHERN CA -----
  { name: 'Monterey Bay',       region: 'Monterey',  provider: 'Surfline',  url: 'https://www.surfline.com/surf-report/monterey-bay/584204214e65fad6a7709d05' },
  { name: 'Monterey Bay Aquarium', region: 'Monterey', provider: 'MBAquarium', url: 'https://www.montereybayaquarium.org/animals/live-cams/monterey-bay-cam' },
  { name: "Lovers Point",       region: 'Monterey',  provider: 'Surfline',  url: 'https://www.surfline.com/surf-report/lovers-point/5842041f4e65fad6a7708bbc' },
  { name: "Mavericks",          region: 'San Mateo', provider: 'Surfline',  url: 'https://www.surfline.com/surf-report/maverick-s/5842041f4e65fad6a7708801' },
  { name: 'Bodega Bay',         region: 'Sonoma',    provider: 'Surfline',  url: 'https://www.surfline.com/surf-reports-forecasts-cams/united-states/california/sonoma-county/bodega-bay/5329735' },
  { name: 'Trinidad State Beach', region: 'Humboldt', provider: 'Surfline', url: 'https://www.surfline.com/surf-report/trinidad-state-beach/640a3fab606c458564b0a46f' },

  // Directory fallback
  { name: 'LiveBeaches · CA Directory', region: 'All', provider: 'LiveBeaches', url: 'https://www.livebeaches.com/state/california/' },
]

export default CAMERAS
export const CAMERA_REGIONS = [...new Set(CAMERAS.map(c => c.region))]
