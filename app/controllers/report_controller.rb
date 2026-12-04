class ReportController < ApplicationController
  include TagSelectable

  before_action :require_login

  def index
    @status = params[:status].presence_in(Report.statuses.keys)
    reports = current_user.reports
                          .includes(:town, report_tags: :tag)
                          .with_attached_photo
                          .order(created_at: :desc)
    reports = reports.where(status: @status) if @status
    @pagy, @reports = pagy(reports, limit: 10)
    redirect_to reports_path(status: @status, page: @pagy.last) unless @pagy.in_range?
  end

  def new
    @report = current_user.reports.build(seen_at: Time.current.change(sec: 0))
  end

  def create
    @report = current_user.reports.build(report_params)
    @report.town = Town.locate(@report.reported_latitude, @report.reported_longitude)
    @report.select_tags(selected_tag_ids, source: "citizen")

    if @report.save
      redirect_to reports_path, notice: "報告を送信しました"
    else
      render :new, status: :unprocessable_content
    end
  end

  def show
    # TODO: ユーザーによる報告詳細ページ
  end

  def edit
    # TODO: 報告編集ページ
  end

  def update
    # TODO: 更新処理 (PATCH)
  end

  def destroy
    # TODO: 削除処理 (DELETE)
  end

  private

  def report_params
    params.expect(report: %i[
      photo seen_at ear_tip trouble description
      reported_latitude reported_longitude gps_latitude gps_longitude
    ])
  end
end
