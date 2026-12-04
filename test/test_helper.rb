ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    # Add more helper methods to be used by all tests here...
  end
end

module SignInHelper
  # fixtures のユーザーは全員パスワード "password" で作成している
  def log_in_as(user, password: "password")
    post login_url, params: { email: user.email, password: password }
  end
end

module ReverseGeocoderHelper
  def stub_reverse_geocoder(result)
    original = GsiReverseGeocoder.method(:lookup)
    GsiReverseGeocoder.define_singleton_method(:lookup) { |*| result }
    yield
  ensure
    GsiReverseGeocoder.define_singleton_method(:lookup, original)
  end
end

class ActiveSupport::TestCase
  include ReverseGeocoderHelper
end

class ActionDispatch::IntegrationTest
  include SignInHelper
end
