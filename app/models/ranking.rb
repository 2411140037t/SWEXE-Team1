# 市民ランキング（ストーリー5）
#
# - 承認された報告1件につき10pt。審査中・却下は0pt
# - ポイントはDBに保存せず、その場で数えて計算する（承認の取り消しや削除でずれないように）
# - 同じポイントの人は同じ順位にする（例: 1位, 1位, 3位）
class Ranking
  # ランキングの1行分
  Entry = Struct.new(:rank, :user, :approved_count) do
    def points
      approved_count * User::POINTS_PER_APPROVED_REPORT
    end
  end

  attr_reader :entries

  def initialize
    @entries = build_entries
  end

  # 上位 limit 位までの行。limit 位に同点の人が複数いれば全員入れる
  def top(limit)
    entries.select { |entry| entry.rank <= limit }
  end

  # そのユーザーの行。承認済みの報告が0件ならランキングに入らないので nil
  def entry_for(user)
    entries.find { |entry| entry.user.id == user.id }
  end

  private

  def build_entries
    rank = 0
    previous_count = nil

    User.ranked.each_with_index.map do |user, index|
      # 前の人と件数が違うときだけ順位を進める（同じなら同じ順位のまま）
      rank = index + 1 if user.approved_count != previous_count
      previous_count = user.approved_count

      Entry.new(rank, user, user.approved_count)
    end
  end
end