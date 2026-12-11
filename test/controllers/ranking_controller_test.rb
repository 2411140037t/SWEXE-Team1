require "test_helper"

class RankingControllerTest < ActionDispatch::IntegrationTest
  test "should redirect index to login when not logged in" do
    get ranking_index_url
    assert_redirected_to login_url
  end

  test "should get index" do
    log_in_as(users(:one))
    get ranking_index_url
    assert_response :success
  end

  test "市民には自分の欄が表示される" do
    log_in_as(users(:one))
    get ranking_index_url
    assert_select "section", text: /あなた/
  end

  test "ニックネームを表示し、本名は表示しない" do
    citizen = users(:one)
    Report.create!(user: citizen, town: towns(:one), status: "approved")

    log_in_as(citizen)
    get ranking_index_url

    assert_select "li", text: /#{citizen.nickname}/
    assert_no_match citizen.name, response.body
  end

  test "職員には自分の欄を表示しない" do
    log_in_as(users(:two))
    get ranking_index_url
    assert_response :success
    assert_select "section", count: 0
  end
end