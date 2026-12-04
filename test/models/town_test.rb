require "test_helper"

class TownTest < ActiveSupport::TestCase
  test "from_address finds town with chome" do
    assert_equal towns(:one), Town.from_address(muni_code: "27227", name: "荒本北一丁目")
  end

  test "from_address finds town without chome" do
    assert_equal towns(:two), Town.from_address(muni_code: "27227", name: "瓢箪山町")
  end

  test "from_address returns nil for another city" do
    assert_nil Town.from_address(muni_code: "27228", name: "荒本北一丁目")
  end

  test "from_address returns nil for unknown chome" do
    assert_nil Town.from_address(muni_code: "27227", name: "荒本北九丁目")
  end

  test "locate returns nil when geocoder fails" do
    stub_reverse_geocoder(nil) do
      assert_nil Town.locate(34.68, 135.60)
    end
  end

  test "kanji_to_number converts kanji numerals" do
    assert_equal 3, Town.kanji_to_number("三")
    assert_equal 10, Town.kanji_to_number("十")
    assert_equal 12, Town.kanji_to_number("十二")
    assert_equal 20, Town.kanji_to_number("二十")
  end

  test "name includes chome" do
    assert_equal "荒本北1丁目", towns(:one).name
    assert_equal "瓢箪山町", towns(:two).name
  end
end
