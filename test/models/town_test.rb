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

  test "summarize groups chome into town and sorts by total, then untreated reports" do
    other_chome = Town.create!(lg_code: "272272", machiaza_id: "0092002", oaza_cho: "荒本北", chome_number: 2)
    create_reports(towns(:one), %w[left right both unknown])
    create_reports(other_chome, %w[none none])
    create_reports(Town.create!(lg_code: "272272", machiaza_id: "0001001", oaza_cho: "西堤楠町", chome_number: 1), %w[left])

    summary = Town.summarize(Report.approved).map { |town| [ town.code, town.oaza_cho, town.total, town.treated, town.untreated, town.unknown ] }
    assert_equal [ [ "0092", "荒本北", 6, 3, 2, 1 ], [ "0158", "瓢箪山町", 1, 0, 1, 0 ], [ "0001", "西堤楠町", 1, 1, 0, 0 ] ], summary
  end

  test "summarize counts only given reports" do
    create_reports(towns(:one), %w[none], status: "pending")
    assert_equal [ "瓢箪山町" ], Town.summarize(Report.approved).map(&:oaza_cho)
  end

  test "name includes chome" do
    assert_equal "荒本北1丁目", towns(:one).name
    assert_equal "瓢箪山町", towns(:two).name
  end

  private

  def create_reports(town, ear_tips, status: "approved")
    ear_tips.each { |ear_tip| Report.create!(user: users(:one), town:, ear_tip:, status:) }
  end
end
