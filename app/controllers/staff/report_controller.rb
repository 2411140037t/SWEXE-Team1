class Staff::ReportController < Staff::BaseController
  include TagSelectable

  before_action :set_report, only: %i[show update]

  def index
    @status = params[:status].presence_in(Report.statuses.keys) || "pending"
    reports = Report.where(status: @status)
                    .includes(:town, report_tags: :tag)
                    .with_attached_photo
                    .order(created_at: @status == "pending" ? :asc : :desc)
    @pagy, @reports = pagy(reports, limit: 10)
    redirect_to staff_reports_path(status: @status, page: @pagy.last) unless @pagy.in_range?
  end

  def show
  end

  def update
    @report.select_tags(selected_tag_ids, source: "staff") if tag_choices_submitted?
    # TODO: 承認・却下（status / reject_reason）の更新もここに追加する

    if @report.save
      redirect_to staff_report_path(@report), notice: "更新しました"
    else
      render :show, status: :unprocessable_content
    end
  end

  private

  def set_report
    @report = Report.includes(report_tags: :tag).find(params[:id])
  end
end