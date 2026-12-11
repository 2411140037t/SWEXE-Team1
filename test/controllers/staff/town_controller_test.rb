require "test_helper"

class Staff::TownControllerTest < ActionDispatch::IntegrationTest
  test "should redirect index to login when not logged in" do
    get staff_towns_url
    assert_redirected_to login_url
  end

  test "should redirect show to login when not logged in" do
    get staff_town_url(towns(:one))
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

  test "should get show when logged in as staff" do
    log_in_as(users(:two))
    get staff_town_url(towns(:one))
    assert_response :success
  end

  private

  def town_rows
    css_select("main li a").map do |row|
      name, bar, total = row.element_children
      [ name.text, total.text, bar["aria-label"] ]
    end
  end
end
