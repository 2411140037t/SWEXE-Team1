class ReportController < ApplicationController
  before_action :require_login

  def index
    @status = params[:status].presence_in(Report.statuses.keys)
    reports = current_user.reports
                          .includes(:town, report_tags: :tag)
                          .with_attached_photo
                          .order(created_at: :desc)
    reports = reports.where(status: @status) if @status
    @pagy, @reports = pagy(reports, limit: 10)
  end

  def new
    # TODO: 報告作成ページ
  end

  def create
    # TODO: 作成処理 (POST)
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
end
