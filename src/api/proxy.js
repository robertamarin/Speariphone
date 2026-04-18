// CORS proxy wrapper.
// Many NOAA endpoints (NDBC, ERDDAP coastwatch) do NOT send Access-Control-Allow-Origin,
// so a browser-based static site cannot fetch them directly.
// We route those requests through a public CORS proxy.
//
// Default: corsproxy.io (free, unauthenticated). Falls back to allorigins on failure.
//
// For production, you should host your own (Cloudflare Worker is ~10 lines) so you're
// not dependent on a third party staying up.

const PROXIES = [
  (url) => `https://corsproxy.io/?${encodeURIComponent(url)}`,
  (url) => `https://api.allorigins.win/raw?url=${encodeURIComponent(url)}`,
]

export async function proxyFetch(url, opts = {}) {
  let lastErr
  for (const wrap of PROXIES) {
    try {
      const res = await fetch(wrap(url), opts)
      if (res.ok) return res
      lastErr = new Error(`Proxy returned ${res.status} for ${url}`)
    } catch (err) {
      lastErr = err
    }
  }
  throw lastErr ?? new Error(`All proxies failed for ${url}`)
}
