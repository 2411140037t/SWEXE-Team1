import { Controller } from "@hotwired/stimulus"
import * as maplibregl from "maplibre-gl"
import mapStyle from "map_style"

const HIGASHIOSAKA_CITY_HALL = [135.601, 34.6795]
const HIGASHIOSAKA_AREA = new maplibregl.LngLatBounds([135.45, 34.55], [135.75, 34.8])

export default class extends Controller {
  static targets = ["map", "latitude", "longitude", "gpsLatitude", "gpsLongitude"]
  static values = { workerUrl: String }

  connect() {
    maplibregl.setWorkerUrl(this.workerUrlValue)
    this.map = new maplibregl.Map({
      container: this.mapTarget,
      style: mapStyle,
      center: HIGASHIOSAKA_CITY_HALL,
      zoom: 13,
      minZoom: 11,
      maxZoom: 18,
      maxBounds: HIGASHIOSAKA_AREA
    })
    this.marker = new maplibregl.Marker()
    this.map.on("click", ({ lngLat }) => this.place(lngLat))

    if (this.latitudeTarget.value && this.longitudeTarget.value) {
      this.show(new maplibregl.LngLat(Number(this.longitudeTarget.value), Number(this.latitudeTarget.value)))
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
