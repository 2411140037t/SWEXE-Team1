class Staff::TownController < Staff::BaseController
  def index
    reports = Report.approved
    @years = reports.fiscal_years
    @year = @years.find { |year| year.to_s == params[:year] }
    reports = reports.in_fiscal_year(@year) if @year
    @towns = Town.summarize(reports).to_a
  end

  def show
    # TODO: 職員用の町別集計詳細ページ
  end
end
