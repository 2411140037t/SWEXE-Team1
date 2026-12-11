class RankingController < ApplicationController
  before_action :require_login

  TOP_LIMIT = 10

  def index
    ranking = Ranking.new
    @entries = ranking.top(TOP_LIMIT)

    # 自分の順位は市民のときだけ出す（職員は報告しないので）
    if current_user.citizen?
      @my_entry = ranking.entry_for(current_user)
      @pending_count = current_user.reports.pending.count
    end
  end
end