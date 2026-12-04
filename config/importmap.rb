# Pin npm packages by running ./bin/importmap

pin "application"
pin "map_style", preload: false
pin "@hotwired/turbo-rails", to: "turbo.min.js"
pin "@hotwired/stimulus", to: "stimulus.min.js"
pin "@hotwired/stimulus-loading", to: "stimulus-loading.js"
pin_all_from "app/javascript/controllers", under: "controllers"
pin "maplibre-gl", preload: false # @6.20.0
