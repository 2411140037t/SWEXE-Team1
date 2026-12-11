require "test_helper"

class RankingTest < ActiveSupport::TestCase
  def create_citizen(nickname)
    User.create!(nickname:, email: "#{nickname}@example.com", password: "password", role: "citizen")
  end

  def add_reports(user, status, count)
    count.times { Report.create!(user:, town: towns(:one), status:, reject_reason: ("写真が不鮮明です" if status == "rejected")) }
  end

  test "承認済みの報告だけを数え、1件10ptになる" do
    alice = create_citizen("alice")
    add_reports(alice, "approved", 2)
    add_reports(alice, "pending", 3)
    add_reports(alice, "rejected", 1)

    entry = Ranking.new.entry_for(alice)

    assert_equal 2, entry.approved_count
    assert_equal 20, entry.points
  end

  test "同じ件数の人は同じ順位になる" do
    alice = create_citizen("alice")
    bob = create_citizen("bob")
    carol = create_citizen("carol")
    add_reports(alice, "approved", 2)
    add_reports(bob, "approved", 2)
    add_reports(carol, "approved", 1)

    ranking = Ranking.new

    assert_equal 1, ranking.entry_for(alice).rank
    assert_equal 1, ranking.entry_for(bob).rank
    assert_equal 3, ranking.entry_for(carol).rank
  end

  test "承認済みの報告がない市民と職員はランキングに入らない" do
    ranking = Ranking.new

    assert_nil ranking.entry_for(users(:one)) # 市民（報告は審査中だけ）
    assert_nil ranking.entry_for(users(:two)) # 職員（承認済みの報告があっても入らない）
  end

  test "上位の件数で切るとき、同点の人は全員入る" do
    alice = create_citizen("alice")
    bob = create_citizen("bob")
    carol = create_citizen("carol")
    add_reports(alice, "approved", 3)
    add_reports(bob, "approved", 2)
    add_reports(carol, "approved", 2)

    top = Ranking.new.top(2)

    assert_equal [ alice, bob, carol ], top.map(&:user)
  end
end