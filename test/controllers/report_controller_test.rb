require "test_helper"

class ReportControllerTest < ActionDispatch::IntegrationTest
  ARAMOTO_KITA = { muni_code: "27227", name: "荒本北一丁目" }.freeze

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

  test "index paginates reports" do
    11.times { @citizen.reports.create!(town: towns(:one)) }
    log_in_as(@citizen)

    get reports_url
    assert_equal 10, report_card_count
    assert_select "nav.pagy[aria-label=?]", "ページ"

    get reports_url(page: 2)
    assert_equal 2, report_card_count
  end

  test "index keeps status filter in pagination links" do
    11.times { @citizen.reports.create!(town: towns(:one)) }
    log_in_as(@citizen)
    get reports_url(status: "pending")
    assert_select "nav.pagy a[href*=?]", "status=pending"
  end

  test "index hides pagination when reports fit in one page" do
    log_in_as(@citizen)
    get reports_url
    assert_select "nav.pagy", count: 0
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

  test "create saves report with tags and town located from the map" do
    log_in_as(@citizen)

    assert_difference -> { @citizen.reports.count }, 1 do
      stub_reverse_geocoder(ARAMOTO_KITA) do
        post reports_url, params: {
          report: valid_report_params,
          tag_choices: { pattern: tags(:chatora).id, condition: [ tags(:injured).id, tags(:thin).id ] }
        }
      end
    end

    assert_redirected_to reports_url
    report = @citizen.reports.order(:id).last
    assert_equal towns(:one), report.town
    assert_in_delta 34.6795, report.reported_latitude
    assert report.photo.attached?
    assert_equal "left", report.ear_tip
    assert_equal [ tags(:chatora), tags(:injured), tags(:thin) ].sort, report.tags.sort
    assert report.report_tags.all?(&:citizen?)
  end

  test "create renders form when location is outside the city" do
    log_in_as(@citizen)

    assert_no_difference -> { Report.count } do
      stub_reverse_geocoder({ muni_code: "27228", name: "どこか一丁目" }) do
        post reports_url, params: { report: valid_report_params }
      end
    end

    assert_response :unprocessable_content
    assert_select "p.text-danger", "東大阪市内を選択してください"
  end

  test "create renders form when geocoder fails" do
    log_in_as(@citizen)

    assert_no_difference -> { Report.count } do
      stub_reverse_geocoder(nil) do
        post reports_url, params: { report: valid_report_params }
      end
    end

    assert_response :unprocessable_content
  end

  test "create rejects non-image photo" do
    log_in_as(@citizen)

    assert_no_difference -> { Report.count } do
      stub_reverse_geocoder(ARAMOTO_KITA) do
        post reports_url, params: { report: valid_report_params.merge(photo: fixture_file_upload("not_image.txt", "text/plain")) }
      end
    end

    assert_response :unprocessable_content
  end

  test "should redirect show to login when not logged in" do
    get report_url(reports(:one))
    assert_redirected_to login_url
  end

  test "should get show" do
    log_in_as(@citizen)
    get report_url(reports(:one))
    assert_response :success
    assert_select "button", "報告を取り消す"
  end

  test "show returns not found for other user's report" do
    log_in_as(@citizen)
    get report_url(reports(:two))
    assert_response :not_found
  end

  test "show displays reject reason for rejected report" do
    reports(:one).update!(status: "rejected", reject_reason: "写真が不鮮明です")
    log_in_as(@citizen)
    get report_url(reports(:one))
    assert_select "p", "写真が不鮮明です"
    assert_select "button", text: "報告を取り消す", count: 0
  end

  test "destroy removes pending report" do
    log_in_as(@citizen)

    assert_difference -> { Report.count }, -1 do
      delete report_url(reports(:one))
    end

    assert_redirected_to reports_url
  end

  test "destroy does not remove reviewed report" do
    reports(:one).update!(status: "approved")
    log_in_as(@citizen)

    assert_no_difference -> { Report.count } do
      delete report_url(reports(:one))
    end

    assert_response :not_found
  end

  test "destroy does not remove other user's report" do
    reports(:two).update!(status: "pending")
    log_in_as(@citizen)

    assert_no_difference -> { Report.count } do
      delete report_url(reports(:two))
    end

    assert_response :not_found
  end

  private

  def valid_report_params
    {
      photo: fixture_file_upload("cat.png", "image/png"),
      seen_at: "2026-12-01T10:30",
      reported_latitude: "34.6795",
      reported_longitude: "135.601",
      ear_tip: "left",
      trouble: "庭に入ってくる",
      description: "公園で見かけました"
    }
  end

  def report_card_count
    css_select("a").count { |link| link["href"].to_s.match?(%r{\A/report/\d+\z}) }
  end
end
