require "net/http"

class GsiReverseGeocoder
  ENDPOINT = URI("https://mreversegeocoder.gsi.go.jp/reverse-geocoder/LonLatToAddress")
  ERRORS = [ IOError, SystemCallError, SocketError, Timeout::Error, OpenSSL::SSL::SSLError, JSON::ParserError ].freeze

  # { muni_code: "27227", name: "荒本北一丁目" } の形で返す。取得できなければ nil
  def self.lookup(latitude, longitude)
    return if latitude.blank? || longitude.blank?

    uri = ENDPOINT.dup
    uri.query = URI.encode_www_form(lat: latitude, lon: longitude)
    response = Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: 3, read_timeout: 3) do |http|
      http.get(uri.request_uri)
    end
    return unless response.is_a?(Net::HTTPSuccess)

    results = JSON.parse(response.body)["results"]
    { muni_code: results["muniCd"], name: results["lv01Nm"] } if results
  rescue *ERRORS => e
    Rails.logger.warn("GsiReverseGeocoder: #{e.class}: #{e.message}")
    nil
  end
end
