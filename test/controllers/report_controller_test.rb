require "test_helper"

class ReportControllerTest < ActionDispatch::IntegrationTest
  setup do
    @citizen = users(:one)
  end

  test "should redirect index to login when not logged in" do
    get reports_url
    assert_redirected_to login_url
  end

  test "should redirect new to login when not logged in" do
    get new_report_url
    assert_redirected_to login_url
  end

  test "should get index" do
    log_in_as(@citizen)
    get reports_url
    assert_response :success
  end

  test "index shows only own reports" do
    log_in_as(@citizen)
    get reports_url
    assert_select "a[href=?]", report_path(reports(:one))
    assert_select "a[href=?]", report_path(reports(:two)), count: 0
  end

  test "index filters reports by status" do
    log_in_as(@citizen)

    get reports_url(status: "pending")
    assert_select "a[aria-current=page]", "審査中"
    assert_select "a[href=?]", report_path(reports(:one))

    get reports_url(status: "approved")
    assert_select "a[href=?]", report_path(reports(:one)), count: 0
  end

  test "index ignores unknown status" do
    log_in_as(@citizen)
    get reports_url(status: "unknown")
    assert_select "a[aria-current=page]", "すべて"
    assert_select "a[href=?]", report_path(reports(:one))
  end

  test "should get new" do
    log_in_as(@citizen)
    get new_report_url
    assert_response :success
  end

  test "should post create" do
    log_in_as(@citizen)
    post reports_url
    assert_response :success
  end

  test "should get show" do
    log_in_as(@citizen)
    get report_url(reports(:one))
    assert_response :success
  end
end
