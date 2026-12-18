import { Controller } from "@hotwired/stimulus"
import * as maplibregl from "maplibre-gl"
import mapStyle from "map_style"

const HIGASHIOSAKA_CITY_HALL = [135.601, 34.6795]
const HIGASHIOSAKA_AREA = new maplibregl.LngLatBounds([135.45, 34.55], [135.75, 34.8])
const REPORTED_COLOR = "#3fb1ce"
const GPS_COLOR = "#f97316"

export default class extends Controller {
  static targets = ["map", "latitude", "longitude", "gpsLatitude", "gpsLongitude", "gpsDistance"]
  static values = { workerUrl: String, readonly: Boolean }

  connect() {
    maplibregl.setWorkerUrl(this.workerUrlValue)
    this.map = new maplibregl.Map({
      container: this.mapTarget,
      style: mapStyle,
      center: HIGASHIOSAKA_CITY_HALL,
      zoom: 13,
      minZoom: 10,
      maxZoom: 18,
      maxBounds: HIGASHIOSAKA_AREA
    })
    this.marker = new maplibregl.Marker({ color: REPORTED_COLOR })
    if (!this.readonlyValue) this.map.on("click", ({ lngLat }) => this.place(lngLat))

    if (this.latitudeTarget.value && this.longitudeTarget.value) {
      this.show(new maplibregl.LngLat(Number(this.longitudeTarget.value), Number(this.latitudeTarget.value)))
      if (this.readonlyValue && this.hasGpsLatitudeTarget) this.showGps()
    } else {
      this.locate()
    }
  }

  disconnect() {
    this.map.remove()
  }

  locate() {
    navigator.geolocation?.getCurrentPosition(({ coords }) => {
      this.gpsLatitudeTarget.value = coords.latitude
      this.gpsLongitudeTarget.value = coords.longitude
      const lngLat = new maplibregl.LngLat(coords.longitude, coords.latitude)
      if (!this.latitudeTarget.value && HIGASHIOSAKA_AREA.contains(lngLat)) this.show(lngLat)
    })
  }

  showGps() {
    if (!this.gpsLatitudeTarget.value || !this.gpsLongitudeTarget.value) return

    const reported = this.marker.getLngLat()
    const gps = new maplibregl.LngLat(Number(this.gpsLongitudeTarget.value), Number(this.gpsLatitudeTarget.value))
    const meters = reported.distanceTo(gps)
    const distance = meters < 1000 ? `${Math.round(meters)}m` : `${(meters / 1000).toFixed(1)}km`
    this.gpsDistanceTarget.textContent = `差分約${distance}`

    if (!HIGASHIOSAKA_AREA.contains(gps)) {
      this.gpsDistanceTarget.textContent += " / 東大阪市外からの報告"
      return
    }

    new maplibregl.Marker({ color: GPS_COLOR }).setLngLat(gps).addTo(this.map)
    this.marker.addTo(this.map)
    const bounds = new maplibregl.LngLatBounds(reported, reported).extend(gps)
    this.map.fitBounds(bounds, { padding: 60, maxZoom: 16, animate: false })
  }

  show(lngLat) {
    this.map.jumpTo({ center: lngLat, zoom: 16 })
    this.place(lngLat)
  }

  place(lngLat) {
    this.marker.setLngLat(lngLat).addTo(this.map)
    this.latitudeTarget.value = lngLat.lat
    this.longitudeTarget.value = lngLat.lng
  }
}
