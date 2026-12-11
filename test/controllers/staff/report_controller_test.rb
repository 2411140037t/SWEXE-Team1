require "test_helper"

class Staff::ReportControllerTest < ActionDispatch::IntegrationTest
  test "should redirect index to login when not logged in" do
    get staff_reports_url
    assert_redirected_to login_url
  end

  test "should redirect show to login when not logged in" do
    get staff_report_url(reports(:one))
    assert_redirected_to login_url
  end

  test "should redirect index to login when logged in as citizen" do
    log_in_as(users(:one))
    get staff_reports_url
    assert_redirected_to login_url
  end

  test "should get index when logged in as staff" do
    log_in_as(users(:two))
    get staff_reports_url
    assert_response :success
  end

  test "index shows pending reports of all users by default" do
    log_in_as(users(:two))
    get staff_reports_url

    assert_select "a[aria-current=page]", "審査中"
    assert_select "a[href=?]", staff_report_path(reports(:one))
    assert_select "a[href=?]", staff_report_path(reports(:two)), count: 0
  end

  test "index filters reports by status" do
    log_in_as(users(:two))
    get staff_reports_url(status: "approved")

    assert_select "a[aria-current=page]", "承認済み"
    assert_select "a[href=?]", staff_report_path(reports(:two))
    assert_select "a[href=?]", staff_report_path(reports(:one)), count: 0
  end

  test "index ignores unknown status" do
    log_in_as(users(:two))
    get staff_reports_url(status: "unknown")
    assert_select "a[aria-current=page]", "審査中"
  end

  test "index shows message when there are no reports" do
    log_in_as(users(:two))
    get staff_reports_url(status: "rejected")
    assert_select "p", "該当する報告はありません"
  end

  test "index lists pending reports from oldest" do
    old_report = users(:one).reports.create!(town: towns(:one), created_at: 1.year.ago)
    log_in_as(users(:two))
    get staff_reports_url

    assert_equal [ old_report, reports(:one) ].map { |report| staff_report_path(report) },
                 css_select("a.rounded-2xl").map { |card| card["href"] }
  end

  test "index lists reviewed reports from newest" do
    old_report = users(:one).reports.create!(town: towns(:one), status: "approved", created_at: 1.year.ago)
    log_in_as(users(:two))
    get staff_reports_url(status: "approved")

    assert_equal [ reports(:two), old_report ].map { |report| staff_report_path(report) },
                 css_select("a.rounded-2xl").map { |card| card["href"] }
  end

  test "index redirects out of range page to last page" do
    10.times { users(:one).reports.create!(town: towns(:one)) }
    log_in_as(users(:two))
    get staff_reports_url(status: "pending", page: 99)
    assert_redirected_to staff_reports_url(status: "pending", page: 2)
  end

  test "header shows staff label only for staff" do
    log_in_as(users(:two))
    get staff_reports_url
    assert_select "header span", "職員アカウントでログイン中"

    delete logout_url
    log_in_as(users(:one))
    get reports_url
    assert_select "header span", count: 0
  end

  test "should get show when logged in as staff" do
    log_in_as(users(:two))
    get staff_report_url(reports(:one))
    assert_response :success
  end

  test "show displays map only when report has location" do
    log_in_as(users(:two))
    get staff_report_url(reports(:one))
    assert_select "[data-map-readonly-value=true]"
    assert_select "input[data-map-target=gpsLatitude][value=?]", "1.5"
    assert_select "input[data-map-target=gpsLongitude][value=?]", "1.5"

    reports(:one).update!(reported_latitude: nil, reported_longitude: nil)
    get staff_report_url(reports(:one))
    assert_response :success
    assert_select "[data-controller=map]", count: 0
  end

  test "show displays similar reports" do
    similar = users(:one).reports.create!(town: towns(:two))
    similar.report_tags.create!(tag: tags(:kijitora))

    log_in_as(users(:two))
    get staff_report_url(reports(:one))
    assert_select "a[target=_blank][href=?]", staff_report_path(similar), count: 1
  end

  test "show offers inactive tags already attached" do
    reports(:two).report_tags.create!(tag: tags(:hidden))
    log_in_as(users(:two))
    get staff_report_url(reports(:two))
    assert_select "input[checked][value=?]", tags(:hidden).id.to_s
  end

  test "show hides reject reason field at first" do
    log_in_as(users(:two))
    get staff_report_url(reports(:one))
    assert_select "fieldset[hidden][disabled] textarea"
    assert_select "dt", text: "却下理由", count: 0
  end

  test "show displays reason of rejected report" do
    reports(:one).update!(status: "rejected", reject_reason: "写真が不鮮明です")
    log_in_as(users(:two))
    get staff_report_url(reports(:one))
    assert_select "dt", "却下理由"
    assert_select "dd", "写真が不鮮明です"
  end

  test "staff should approve report" do
    log_in_as(users(:two))
    patch staff_report_url(reports(:one)), params: { report: { status: "approved", ear_tip: "none" } }

    assert_redirected_to staff_reports_url
    assert reports(:one).reload.approved?
    assert reports(:one).ear_tip_none?
  end

  test "staff should reject report with reason" do
    log_in_as(users(:two))
    patch staff_report_url(reports(:one)), params: { report: { status: "rejected", reject_reason: "写真が不鮮明です" } }

    assert_redirected_to staff_reports_url
    assert reports(:one).reload.rejected?
    assert_equal "写真が不鮮明です", reports(:one).reject_reason
  end

  test "staff should not reject report without reason" do
    log_in_as(users(:two))
    patch staff_report_url(reports(:one)), params: { report: { status: "rejected", reject_reason: " " } }

    assert_response :unprocessable_content
    assert_select "p", "却下する場合は理由を入力してください"
    assert_select "fieldset:not([hidden]) textarea"
    assert_select "span", "審査中"
    assert reports(:one).reload.pending?
  end

  test "staff should change decision of reviewed report" do
    reports(:one).update!(status: "rejected", reject_reason: "写真が不鮮明です")
    log_in_as(users(:two))
    patch staff_report_url(reports(:one)), params: { report: { status: "approved", reject_reason: "写真が不鮮明です" } }

    assert reports(:one).reload.approved?
    assert_nil reports(:one).reject_reason
  end

  test "staff should not set unknown status or ear tip" do
    log_in_as(users(:two))
    [ { status: "unknown" }, { status: "approved", ear_tip: "middle" } ].each do |attributes|
      patch staff_report_url(reports(:one)), params: { report: attributes }
      assert_response :unprocessable_content
      assert reports(:one).reload.pending?
    end
  end

  test "citizen should not approve report" do
    log_in_as(users(:one))
    patch staff_report_url(reports(:one)), params: { report: { status: "approved" } }

    assert_redirected_to login_url
    assert reports(:one).reload.pending?
  end

  test "staff should change tags" do
    log_in_as(users(:two))
    patch staff_report_url(reports(:one)), params: {
      report: { status: "approved" },
      tag_choices: { pattern: tags(:chatora).id, condition: [ "", tags(:injured).id ] }
    }

    assert_redirected_to staff_reports_url
    assert_equal [ tags(:chatora), tags(:injured) ].sort, reports(:one).reload.tags.sort
  end

  test "staff should remove all condition tags" do
    reports(:one).report_tags.create!(tag: tags(:injured), source: "citizen")

    log_in_as(users(:two))
    patch staff_report_url(reports(:one)), params: {
      report: { status: "approved" },
      tag_choices: { pattern: tags(:kijitora).id, condition: [ "" ] }
    }

    assert_equal [ tags(:kijitora) ], reports(:one).reload.tags
  end

  test "staff should change single choice tag sent as array" do
    log_in_as(users(:two))
    patch staff_report_url(reports(:one)), params: { report: { status: "approved" }, tag_choices: { pattern: [ tags(:chatora).id ] } }

    assert_redirected_to staff_reports_url
    assert_equal [ tags(:chatora) ], reports(:one).reload.tags
  end

  test "staff should not set two tags in single choice category" do
    log_in_as(users(:two))
    patch staff_report_url(reports(:one)), params: {
      report: { status: "approved" },
      tag_choices: { pattern: [ tags(:kijitora).id, tags(:chatora).id ] }
    }

    assert_response :unprocessable_content
    assert_equal [ tags(:kijitora) ], reports(:one).reload.tags
  end

  test "staff should remove all tags with empty tag choices" do
    log_in_as(users(:two))
    patch staff_report_url(reports(:one)), params: { report: { status: "approved" }, tag_choices: "" }

    assert_redirected_to staff_reports_url
    assert_empty reports(:one).reload.tags
  end

  test "citizen should not change tags" do
    log_in_as(users(:one))
    patch staff_report_url(reports(:one)), params: { tag_choices: { pattern: tags(:chatora).id } }

    assert_redirected_to login_url
    assert_equal [ tags(:kijitora) ], reports(:one).reload.tags
  end
end
