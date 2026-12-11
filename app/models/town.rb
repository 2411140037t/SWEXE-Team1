class Town < ApplicationRecord
  ADDRESS_PATTERN = /\A(?<oaza_cho>.+?)(?:(?<chome>[一二三四五六七八九十]+)丁目)?\z/
  KANJI_DIGITS = "〇一二三四五六七八九"

  # 町字IDの上4桁が町、下3桁が丁目を表す
  CODE_SQL = "substr(towns.machiaza_id, 1, 4)"

  has_many :reports

  scope :with_code, ->(code) { where("#{CODE_SQL} = ?", code) }

  # 丁目をまとめた町ごとの報告数。合計の多い順
  def self.summarize(reports)
    joins(:reports).merge(reports).group(Arel.sql(CODE_SQL), :oaza_cho).select(<<~SQL.squish).order("total DESC, untreated DESC, code")
      #{CODE_SQL} AS code,
      oaza_cho,
      COUNT(*) AS total,
      COUNT(*) FILTER (WHERE reports.ear_tip IN ('left', 'right', 'both')) AS treated,
      COUNT(*) FILTER (WHERE reports.ear_tip = 'none') AS untreated,
      COUNT(*) FILTER (WHERE reports.ear_tip = 'unknown') AS unknown
    SQL
  end

  def self.locate(latitude, longitude)
    address = GsiReverseGeocoder.lookup(latitude, longitude) or return
    from_address(**address)
  end

  # 逆ジオコーダが返す市区町村コード（5桁）と「荒本北一丁目」のような名称から探す
  def self.from_address(muni_code:, name:)
    match = ADDRESS_PATTERN.match(name.to_s) or return
    chome_number = kanji_to_number(match[:chome]) if match[:chome]

    where("lg_code LIKE ?", "#{sanitize_sql_like(muni_code.to_s)}_")
      .find_by(oaza_cho: match[:oaza_cho], chome_number: chome_number)
  end

  def self.kanji_to_number(kanji)
    return KANJI_DIGITS.index(kanji) unless kanji.include?("十")

    tens, ones = kanji.split("十", 2)
    (tens.empty? ? 1 : KANJI_DIGITS.index(tens)) * 10 + (ones.empty? ? 0 : KANJI_DIGITS.index(ones))
  end

  def name
    chome_number ? "#{oaza_cho}#{chome_number}丁目" : oaza_cho
  end
end
