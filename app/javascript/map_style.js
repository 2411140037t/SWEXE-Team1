const FONT = ["NotoSansJP-Regular"]
const TEXT_HALO = { "text-halo-color": "#ffffff", "text-halo-width": 1.5 }

const withFlag17 = (condition) => [
  "step", ["zoom"],
  ["all", condition, ["!=", ["get", "vt_flag17"], 2]],
  17, ["all", condition, ["!=", ["get", "vt_flag17"], 0]]
]

const byRoadClass = (motorway, national, prefectural, other) =>
  ["match", ["get", "vt_rdctg"], "高速自動車国道等", motorway, "国道", national, "都道府県道", prefectural, other]

const isUnderground = ["in", ["get", "vt_railstate"], ["literal", ["地下", "トンネル"]]]

const label = (id, codes, { minzoom = 0, maxzoom = 24, size, color }) => ({
  id,
  type: "symbol",
  source: "gsi",
  "source-layer": "Anno",
  minzoom,
  maxzoom,
  filter: withFlag17(["all", ["==", ["geometry-type"], "Point"], ["has", "vt_text"], codes]),
  layout: { "text-field": ["get", "vt_text"], "text-font": FONT, "text-size": size },
  paint: { "text-color": color, ...TEXT_HALO }
})

const codeIn = (...codes) => ["in", ["get", "vt_code"], ["literal", codes]]
const codeBetween = (min, max) => ["all", [">=", ["get", "vt_code"], min], ["<", ["get", "vt_code"], max]]

export default {
  version: 8,
  glyphs: "https://gsi-cyberjapan.github.io/optimal_bvmap/glyphs/{fontstack}/{range}.pbf",
  sources: {
    gsi: {
      type: "vector",
      tiles: ["https://cyberjapandata.gsi.go.jp/xyz/optimal_bvmap-v1/{z}/{x}/{y}.pbf"],
      minzoom: 4,
      maxzoom: 16,
      attribution: '<a href="https://maps.gsi.go.jp/development/ichiran.html" target="_blank">国土地理院ベクトルタイル</a>'
    }
  },
  layers: [
    { id: "background", type: "background", paint: { "background-color": "#f4f2ee" } },
    { id: "water", type: "fill", source: "gsi", "source-layer": "WA", paint: { "fill-color": "#bfdcf0" } },
    {
      id: "building", type: "fill", source: "gsi", "source-layer": "BldA", minzoom: 14,
      paint: { "fill-color": "#e8e3db", "fill-outline-color": "#d8d0c4" }
    },
    {
      id: "river", type: "line", source: "gsi", "source-layer": "RvrCL",
      paint: { "line-color": "#9ccae8", "line-width": ["interpolate", ["linear"], ["zoom"], 12, 0.5, 16, 2] }
    },
    {
      id: "road-casing", type: "line", source: "gsi", "source-layer": "RdCL",
      layout: { "line-cap": "round", "line-join": "round", "line-sort-key": ["get", "vt_lvorder"] },
      paint: {
        "line-color": byRoadClass("#e0914a", "#e2b85f", "#ddcc8c", "#d6cec2"),
        "line-width": [
          "interpolate", ["exponential", 1.5], ["zoom"],
          10, byRoadClass(2.5, 2, 1.5, 0),
          14, byRoadClass(6, 5.5, 4, 2.4),
          17, byRoadClass(17, 15, 13, 8),
          18, byRoadClass(32, 28, 24, 15)
        ]
      }
    },
    {
      id: "road", type: "line", source: "gsi", "source-layer": "RdCL",
      layout: { "line-cap": "round", "line-join": "round", "line-sort-key": ["get", "vt_lvorder"] },
      paint: {
        "line-color": byRoadClass("#f7b267", "#ffd98a", "#fff1b3", "#ffffff"),
        "line-width": [
          "interpolate", ["exponential", 1.5], ["zoom"],
          10, byRoadClass(1.5, 1.2, 0.8, 0),
          14, byRoadClass(4, 3.5, 2.5, 1.2),
          17, byRoadClass(14, 12, 10, 6),
          18, byRoadClass(27, 23, 19, 12)
        ]
      }
    },
    {
      id: "railway-underground", type: "line", source: "gsi", "source-layer": "RailCL",
      filter: isUnderground,
      paint: { "line-color": "#b9b2a8", "line-width": 1.5, "line-dasharray": [2, 2] }
    },
    {
      id: "railway", type: "line", source: "gsi", "source-layer": "RailCL",
      filter: ["!", isUnderground],
      paint: { "line-color": "#8a827a", "line-width": ["interpolate", ["linear"], ["zoom"], 10, 1, 16, 4] }
    },
    {
      id: "railway-dash", type: "line", source: "gsi", "source-layer": "RailCL", minzoom: 13,
      filter: ["!", isUnderground],
      paint: { "line-color": "#ffffff", "line-width": ["interpolate", ["linear"], ["zoom"], 13, 1, 16, 2], "line-dasharray": [3, 3] }
    },
    {
      id: "city-boundary", type: "line", source: "gsi", "source-layer": "AdmBdry",
      filter: ["==", ["get", "vt_code"], 1212],
      paint: { "line-color": "#a0938a", "line-width": 1.5, "line-dasharray": [4, 2] }
    },
    label("label-city", codeIn(110), { maxzoom: 13, size: 16, color: "#4a4038" }),
    label("label-facility", ["all", codeBetween(500, 1000), ["!=", ["get", "vt_code"], 800]], { minzoom: 15, size: 11, color: "#7a736c" }),
    label("label-town", codeIn(210, 220, 800), { minzoom: 13, size: 12, color: "#8a7666" }),
    label("label-interchange", codeBetween(2941, 2946), { minzoom: 12, size: 11, color: "#b5651d" }),
    label("label-railway", codeIn(421), { minzoom: 12, size: 11, color: "#6f6860" }),
    label("label-station", codeIn(422), { minzoom: 12, size: 13, color: "#2f2a26" })
  ]
}
