require "test_helper"

class Staff::TownControllerTest < ActionDispatch::IntegrationTest
  test "should redirect index to login when not logged in" do
    get staff_towns_url
    assert_redirected_to login_url
  end

  test "should redirect show to login when not logged in" do
    get staff_town_url("0092")
    assert_redirected_to login_url
  end

  test "should redirect index to login when logged in as citizen" do
    log_in_as(users(:one))
    get staff_towns_url
    assert_redirected_to login_url
  end

  test "should get index when logged in as staff" do
    log_in_as(users(:two))
    get staff_towns_url
    assert_response :success
  end

  test "index shows number of approved reports by ear tip" do
    Report.create!(user: users(:one), town: towns(:two), status: "approved", ear_tip: "left")
    log_in_as(users(:two))
    get staff_towns_url

    assert_equal [ [ "瓢箪山町", "2件", "手術済み 1件、未手術 1件、不明 0件" ] ], town_rows
    assert_equal [ "50%", "50%", "" ], css_select("[role=img] span").map(&:text)
    assert_select "a[href=?]", staff_town_path("0158")
  end

  test "index filters reports by fiscal year" do
    Report.create!(user: users(:one), town: towns(:one), status: "approved", seen_at: "2026-03-31 23:59")
    log_in_as(users(:two))

    get staff_towns_url(year: 2025)
    assert_select "a[aria-current=page]", "2025年度"
    assert_equal [ [ "荒本北", "1件", "手術済み 0件、未手術 0件、不明 1件" ] ], town_rows

    get staff_towns_url(year: 2026)
    assert_equal [ [ "瓢箪山町", "1件", "手術済み 0件、未手術 1件、不明 0件" ] ], town_rows
  end

  test "index ignores unknown fiscal year" do
    log_in_as(users(:two))
    get staff_towns_url(year: "unknown")
    assert_select "a[aria-current=page]", "全期間"
    assert_equal 1, town_rows.size
  end

  test "index shows message when there are no approved reports" do
    Report.approved.destroy_all
    log_in_as(users(:two))
    get staff_towns_url
    assert_select "p", "承認済みの報告はありません"
  end

  test "index keeps fiscal year in town links" do
    log_in_as(users(:two))
    get staff_towns_url(year: 2026)
    assert_select "a[href=?]", staff_town_path("0158", year: 2026)
  end

  test "should redirect show to login when logged in as citizen" do
    log_in_as(users(:one))
    get staff_town_url("0158")
    assert_redirected_to login_url
  end

  test "show lists only approved reports of all chome in the town" do
    other_chome = Town.create!(lg_code: "272272", machiaza_id: "0092002", oaza_cho: "荒本北", chome_number: 2)
    old_report = Report.create!(user: users(:one), town: towns(:one), status: "approved", ear_tip: "left", created_at: 1.day.ago)
    new_report = Report.create!(user: users(:one), town: other_chome, status: "approved", ear_tip: "none")
    log_in_as(users(:two))
    get staff_town_url("0092")

    assert_select "h1", "荒本北"
    assert_select "[role=img][aria-label=?]", "手術済み 1件、未手術 1件、不明 0件"
    assert_equal [ new_report, old_report ].map { |report| staff_report_path(report) }, report_links
  end

  test "show filters reports by fiscal year" do
    report = Report.create!(user: users(:one), town: towns(:two), status: "approved", seen_at: "2026-03-31 23:59")
    log_in_as(users(:two))
    get staff_town_url("0158", year: 2025)

    assert_equal [ staff_report_path(report) ], report_links
    assert_select "nav a[href=?]", staff_town_path("0158"), "全期間"
    assert_select "a[href=?]", staff_towns_path(year: 2025)
  end

  test "show paginates reports" do
    10.times { Report.create!(user: users(:one), town: towns(:two), status: "approved") }
    log_in_as(users(:two))

    get staff_town_url("0158")
    assert_equal 10, report_links.size
    get staff_town_url("0158", page: 2)
    assert_equal 1, report_links.size
    get staff_town_url("0158", page: 99)
    assert_redirected_to staff_town_url("0158", page: 2)
  end

  test "show displays message when there are no approved reports" do
    log_in_as(users(:two))
    get staff_town_url("0092")
    assert_select "p", "承認済みの報告はありません"
  end

  test "show returns not found for unknown town" do
    log_in_as(users(:two))
    get staff_town_url("9999")
    assert_response :not_found
  end

  private

  def report_links
    css_select("main a[href^='/staff/report/']").map { |link| link["href"] }
  end

  def town_rows
    css_select("main li a").map do |row|
      name, bar, total = row.element_children
      [ name.text, total.text, bar["aria-label"] ]
    end
  end
end
