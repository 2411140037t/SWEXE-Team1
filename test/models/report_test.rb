require "test_helper"

class ReportTest < ActiveSupport::TestCase
  setup do
    @report = reports(:one) # fixtures でキジトラ（citizen）が付いている
  end

  test "select_tags replaces tags on save" do
    @report.select_tags([ tags(:chatora).id, tags(:kitten).id ], source: "citizen")
    assert @report.save

    assert_equal [ tags(:chatora), tags(:kitten) ].sort, @report.reload.tags.sort
  end

  test "can choose multiple tags in condition" do
    @report.select_tags([ tags(:injured).id, tags(:thin).id ], source: "citizen")
    assert @report.save
    assert_equal 2, @report.reload.tags.count
  end

  test "cannot choose two tags in a single choice category" do
    @report.select_tags([ tags(:kijitora).id, tags(:chatora).id ], source: "citizen")

    assert_not @report.save
    assert_includes @report.errors.full_messages_for(:tags).join, "柄"
    assert_equal [ tags(:kijitora) ], @report.reload.tags, "保存に失敗したらタグは変わらない"
  end

  test "staff edit keeps citizen source for kept tags and marks new ones as staff" do
    @report.select_tags([ tags(:kijitora).id, tags(:injured).id ], source: "staff")
    assert @report.save

    sources = @report.reload.report_tags.to_h { |report_tag| [ report_tag.tag, report_tag.source ] }
    assert_equal "citizen", sources[tags(:kijitora)]
    assert_equal "staff", sources[tags(:injured)]
  end

  test "unknown tag ids and blanks are ignored" do
    @report.select_tags([ "", "999999", tags(:kitten).id ], source: "citizen")
    assert @report.save
    assert_equal [ tags(:kitten) ], @report.reload.tags
  end

  test "tags_by_category groups tags by category label" do
    @report.select_tags([ tags(:chatora).id, tags(:thin).id, tags(:injured).id ], source: "citizen")
    @report.save!

    grouped = @report.reload.tags_by_category
    assert_equal [ "柄", "様子" ], grouped.keys
    assert_equal [ tags(:injured), tags(:thin) ], grouped["様子"]
  end

  test "inactive tag cannot be newly added" do
    @report.select_tags([ tags(:hidden).id ], source: "citizen")
    assert @report.save
    assert_empty @report.reload.tags
  end

  test "inactive tag already attached is kept when submitted" do
    report = reports(:two)
    report.report_tags.create!(tag: tags(:hidden), source: "citizen")

    report.select_tags([ tags(:hidden).id ], source: "staff")
    assert report.save
    assert_equal [ tags(:hidden) ], report.reload.tags
  end

  test "photo must not be svg" do
    svg = '<svg xmlns="http://www.w3.org/2000/svg"></svg>'
    @report.photo.attach(io: StringIO.new(svg), filename: "cat.svg", content_type: "image/svg+xml")

    assert_not @report.valid?
    assert @report.errors.include?(:photo)
  end

  test "seen_at must not be in the future" do
    freeze_time do
      @report.seen_at = Time.current
      assert @report.valid?

      @report.seen_at = 1.minute.from_now
      assert_not @report.valid?
      assert @report.errors.include?(:seen_at)
    end
  end

  test "fiscal year starts in April" do
    march = create_report(tags: [], seen_at: "2026-03-31 23:59:59")
    april = create_report(tags: [], seen_at: "2026-04-01 00:00:00")
    without_seen_at = create_report(tags: [], created_at: "2025-04-01 00:00:00")

    assert_equal [ march, without_seen_at ], Report.in_fiscal_year(2025).order(:id).to_a
    assert_includes Report.in_fiscal_year(2026), april
    assert_equal [ 2026, 2025 ], Report.fiscal_years
  end

  test "similar_reports returns reports with the same pattern" do
    similar = create_report(tags: [ :kijitora ])
    create_report(tags: [ :chatora ])
    create_report(tags: [ :kijitora ], status: "rejected", reject_reason: "写真が不鮮明です")

    assert_equal [ similar ], @report.similar_reports.to_a
  end

  test "similar_reports is ordered by number of matching tags ignoring unknown ones" do
    unknown_age = Tag.create!(category: "age", name: "わからない")
    @report.report_tags.create!([ { tag: tags(:injured) }, { tag: unknown_age } ])
    two_matches = create_report(tags: [ :kijitora, :injured ], created_at: 2.days.ago)
    one_match = create_report(tags: [ :kijitora ], created_at: 1.day.ago)
    one_match.report_tags.create!(tag: unknown_age)

    assert_equal [ two_matches, one_match ], @report.reload.similar_reports.to_a
  end

  test "similar_reports returns at most 10 reports" do
    11.times { create_report(tags: [ :kijitora ]) }
    assert_equal 10, @report.similar_reports.to_a.size
  end

  test "similar_reports is empty without pattern" do
    create_report(tags: [ :kijitora ])

    assert_empty create_report(tags: [ :injured ]).similar_reports.to_a
  end

  test "similar_reports is empty when pattern is other" do
    other = Tag.create!(category: "pattern", name: "その他")
    reports = Array.new(2) { create_report(tags: [ :injured ]) }
    reports.each { |report| report.report_tags.create!(tag: other) }

    assert_empty reports.first.similar_reports.to_a
  end

  private

  def create_report(tags:, **attributes)
    users(:one).reports.create!(town: towns(:one), **attributes).tap do |report|
      tags.each { |name| report.report_tags.create!(tag: tags(name)) }
    end
  end
end
