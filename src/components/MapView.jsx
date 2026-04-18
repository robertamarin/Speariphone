import { useEffect, useRef } from 'react'
import { MapContainer, TileLayer, Marker, Popup, useMap } from 'react-leaflet'
import L from 'leaflet'
import 'leaflet/dist/leaflet.css'
import './MapView.css'

// Fix default marker icons for bundlers
delete L.Icon.Default.prototype._getIconUrl
L.Icon.Default.mergeOptions({
  iconRetinaUrl: 'https://unpkg.com/leaflet@1.9.4/dist/images/marker-icon-2x.png',
  iconUrl: 'https://unpkg.com/leaflet@1.9.4/dist/images/marker-icon.png',
  shadowUrl: 'https://unpkg.com/leaflet@1.9.4/dist/images/marker-shadow.png',
})

function selectedIcon() {
  return L.divIcon({
    className: 'site-marker selected',
    html: '<div class="marker-dot selected"></div>',
    iconSize: [18, 18],
    iconAnchor: [9, 9],
  })
}

function defaultIcon() {
  return L.divIcon({
    className: 'site-marker',
    html: '<div class="marker-dot"></div>',
    iconSize: [14, 14],
    iconAnchor: [7, 7],
  })
}

function FlyTo({ lat, lng }) {
  const map = useMap()
  useEffect(() => {
    if (lat != null && lng != null) {
      map.flyTo([lat, lng], 10, { duration: 0.8 })
    }
  }, [lat, lng, map])
  return null
}

export default function MapView({ sites, selectedSiteId, onSiteSelect }) {
  const selected = sites.find(s => s.id === selectedSiteId)
  const mapRef = useRef(null)

  return (
    <section className="map-section card">
      <div className="section-header">
        <h2>Site Map</h2>
        <span className="section-subtitle">{sites.length} California sites</span>
      </div>
      <div className="map-wrapper">
        <MapContainer
          center={[selected?.lat ?? 36.5, selected?.lng ?? -121.5]}
          zoom={6}
          scrollWheelZoom={false}
          className="leaflet-map"
          ref={mapRef}
        >
          <TileLayer
            attribution='&copy; <a href="https://www.openstreetmap.org/copyright">OSM</a>'
            url="https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png"
          />
          {selected && <FlyTo lat={selected.lat} lng={selected.lng} />}
          {sites.map(site => (
            <Marker
              key={site.id}
              position={[site.lat, site.lng]}
              icon={site.id === selectedSiteId ? selectedIcon() : defaultIcon()}
              eventHandlers={{
                click: () => onSiteSelect(site.id),
              }}
            >
              <Popup>
                <strong>{site.name}</strong>
                <br />
                <small>{site.county} County</small>
                <br />
                <em>{site.structure.join(', ')}</em>
              </Popup>
            </Marker>
          ))}
        </MapContainer>
      </div>
    </section>
  )
}
