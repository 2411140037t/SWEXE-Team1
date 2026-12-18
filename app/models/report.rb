class Report < ApplicationRecord
  belongs_to :user
  belongs_to :town

  has_one_attached :photo

  has_many :report_tags, dependent: :destroy, autosave: true
  has_many :tags, through: :report_tags

  enum :ear_tip, { left: "left", right: "right", both: "both", none: "none", unknown: "unknown" }, default: "unknown", prefix: true, validate: true
  enum :status, { pending: "pending", approved: "approved", rejected: "rejected" }, default: "pending", validate: true

  STATUS_LABELS = { "pending" => "審査中", "approved" => "承認済み", "rejected" => "却下" }.freeze
  EAR_TIP_LABELS = { "left" => "左", "right" => "右", "both" => "両方", "none" => "なし", "unknown" => "わからない" }.freeze
  REJECT_REASON_TEMPLATES = {
    "猫を確認できない" => "写真から猫を確認できませんでした。",
    "写真が不鮮明" => "写真が不鮮明なため、猫の特徴を確認できませんでした。",
    "発見場所の誤り" => "地図で指定された発見場所が正しくないため、確認できませんでした。",
    "写真と場所の不一致" => "写真に写っている場所と、地図で指定された発見場所が一致しませんでした。",
    "飼い猫の可能性" => "飼い猫の可能性が高いため、対象外としました。",
    "不適切な内容" => "報告に不適切な内容が含まれています。"
  }.freeze

  validates :seen_at, comparison: { less_than_or_equal_to: -> { Time.current }, message: "は現在の時刻よりも前を選択してください" }, allow_nil: true
  validates :reject_reason, presence: true, if: :rejected?
  validate :one_tag_per_single_choice_category
  validate :photo_must_be_image

  # 年度は4月始まり。発見日時がなければ報告日時で判定する
  scope :in_fiscal_year, ->(year) {
    start = Time.zone.local(year, 4)
    where("COALESCE(reports.seen_at, reports.created_at) >= ?", start)
      .where("COALESCE(reports.seen_at, reports.created_at) < ?", start.next_year)
  }

  before_save { self.reject_reason = nil unless rejected? }

  # 報告が存在する年度。新しい順
  def self.fiscal_years
    pluck(:seen_at, :created_at).map { |seen_at, created_at| (seen_at || created_at).months_ago(3).year }.uniq.sort.reverse
  end

  # 選ばれたタグに付け替える。保存は save のときにまとめて行う
  # - 外されたタグは削除予約
  # - 新しく選ばれたタグは source 付きで追加
  # - そのまま残ったタグは、最初に付けた人の source を保つ
  def select_tags(tag_ids, source:)
    attached_ids = report_tags.map(&:tag_id)

    # 新しく付けられるのは有効なタグだけ。すでに付いているタグは無効化されていても残せる
    selected_ids = Tag.where(id: Array(tag_ids).compact_blank).filter_map do |tag|
      tag.id if tag.active? || attached_ids.include?(tag.id)
    end

    report_tags.each do |report_tag|
      report_tag.mark_for_destruction unless selected_ids.include?(report_tag.tag_id)
    end

    (selected_ids - attached_ids).each do |tag_id|
      report_tags.build(tag_id: tag_id, source: source)
    end
  end

  def status_label
    STATUS_LABELS.fetch(status)
  end

  def located?
    reported_latitude.present? && reported_longitude.present?
  end

  # 柄が同じ報告。一致するタグが多い順
  def similar_reports
    pattern = tags.find { |tag| tag.category_pattern? && !tag.other? }
    return Report.none unless pattern

    Report.where(status: %w[pending approved])
          .where.not(id: id)
          .where(id: pattern.report_tags.select(:report_id))
          .joins(:report_tags).merge(ReportTag.where(tag: known_tags))
          .group(:id)
          .order(Arel.sql("COUNT(*) DESC"), created_at: :desc)
          .limit(10)
  end

  def known_tags
    tags.reject(&:unknown?)
  end

  # 削除予約されたものを除いた、現在のタグ
  def current_tags
    report_tags.reject(&:marked_for_destruction?).map(&:tag)
  end

  # { "柄" => [茶トラ], "様子" => [怪我あり, やせている] } の形で返す（詳細画面の表示用）
  def tags_by_category
    current_tags.sort_by { |tag| [ Tag::CATEGORY_LABELS.keys.index(tag.category), tag.position ] }
                .group_by(&:category_label)
  end

  # 一覧カードに出すタグ。柄と様子を1つずつ
  def summary_tags
    known = current_tags.reject(&:unknown?)
    [ known.find(&:category_pattern?), known.find(&:category_condition?) ].compact
  end

  private

  def one_tag_per_single_choice_category
    current_tags.select(&:single_choice?).group_by(&:category).each do |category, tags|
      next if tags.size <= 1

      errors.add(:tags, "の「#{Tag::CATEGORY_LABELS[category]}」は1つだけ選んでください")
    end
  end

  def photo_must_be_image
    errors.add(:photo, "は画像を選んでください") if photo.attached? && !photo.variable?
  end
end
