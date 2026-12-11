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
    load_similar_reports
  end

  def update
    @report.assign_attributes(params.expect(report: %i[status ear_tip reject_reason]))
    @report.select_tags(selected_tag_ids, source: "staff") if tag_choices_submitted?

    if @report.save
      redirect_to staff_reports_path, notice: "報告を「#{@report.status_label}」として保存しました"
    else
      @report.restore_attributes(%w[status])
      load_similar_reports
      render :show, status: :unprocessable_content
    end
  end

  private

  def set_report
    @report = Report.includes(report_tags: :tag).find(params[:id])
  end

  def load_similar_reports
    @similar_reports = @report.similar_reports.preload(:town, :tags).with_attached_photo.to_a
  end
end
