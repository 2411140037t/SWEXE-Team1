class Staff::TownController < Staff::BaseController
  before_action :set_approved_reports

  def index
    @towns = Town.summarize(@approved_reports).to_a
  end

  def show
    towns = Town.with_code(params[:code])
    @town_name = towns.first!.oaza_cho
    @summary = towns.summarize(@approved_reports).first
    reports = @approved_reports.where(town: towns)
                               .includes(:town, report_tags: :tag)
                               .with_attached_photo
                               .order(created_at: :desc)
    @pagy, @reports = pagy(reports, limit: 10)
    redirect_to staff_town_path(params[:code], year: @year, page: @pagy.last) unless @pagy.in_range?
  end

  private

  def set_approved_reports
    @approved_reports = Report.approved
    @years = @approved_reports.fiscal_years
    @year = @years.find { |year| year.to_s == params[:year] }
    @approved_reports = @approved_reports.in_fiscal_year(@year) if @year
  end
end
