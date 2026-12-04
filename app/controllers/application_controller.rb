class ApplicationController < ActionController::Base
  include Pagy::Method

  before_action { Pagy::I18n.locale = "ja" }

  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  helper_method :current_user

  private

  def current_user
    @current_user ||= User.find_by(id: session[:user_id])
  end

  def require_login
    redirect_to login_path unless current_user
  end

  def redirect_if_logged_in
    redirect_to home_path if current_user
  end

  def home_path
    current_user.staff? ? staff_reports_path : reports_path
  end
end
