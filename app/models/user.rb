class User < ApplicationRecord
  has_many :reports

  enum :role, { citizen: "citizen", staff: "staff" }, default: "citizen"

  has_secure_password

  normalizes :email, with: ->(email) { email.strip.downcase }
  validates :email, presence: true, uniqueness: true

  POINTS_PER_APPROVED_REPORT = 10

  # ランキング用：承認済みの報告が1件以上ある市民を、件数の多い順に並べる
  # 件数は approved_count という名前で取り出せる（user.approved_count）
  scope :ranked, -> {
    citizen
      .joins(:reports).merge(Report.approved)
      .group(:id)
      .select("users.*, COUNT(reports.id) AS approved_count")
      .order("approved_count DESC, users.id ASC")
  }

  # ランキングなど、ほかの市民に見える画面で使う名前（本名は出さない）
  def display_name
    nickname.presence || "名無しさん"
  end
end