require "csv"

# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).

# 猫の特徴タグ（何回実行しても重複しない）
# [カテゴリ, 名前, チップの丸の色]
TAGS = [
  [ "pattern", "キジトラ", "#8B6B4A" ],
  [ "pattern", "茶トラ", "#E8913A" ],
  [ "pattern", "サバトラ", "#8E9AA6" ],
  [ "pattern", "三毛", "#F2C38B" ],
  [ "pattern", "サビ", "#5A3B2E" ],
  [ "pattern", "黒", "#222222" ],
  [ "pattern", "白", "#FFFFFF" ],
  [ "pattern", "グレー", "#9E9E9E" ],
  [ "pattern", "ハチワレ", "#444444" ],
  [ "pattern", "その他", nil ],
  [ "coat_length", "短毛", nil ],
  [ "coat_length", "長毛", nil ],
  [ "coat_length", "わからない", nil ],
  [ "age", "子猫", nil ],
  [ "age", "成猫", nil ],
  [ "age", "わからない", nil ],
  [ "collar", "あり", nil ],
  [ "collar", "なし", nil ],
  [ "collar", "わからない", nil ],
  [ "condition", "怪我あり", nil ],
  [ "condition", "やせている", nil ],
  [ "condition", "人なれしている", nil ]
].freeze

TAGS.each_with_index do |(category, name, color), index|
  tag = Tag.find_or_initialize_by(category: category, name: name)
  tag.update!(color: color, position: index)
end

# 町字マスタデータ（出典: デジタル庁 アドレス・ベース・レジストリ）
towns = CSV.read(Rails.root.join("db/data/mt_town_city272272.csv"), headers: true, encoding: "bom|utf-8").map do |row|
  { lg_code: row["lg_code"], machiaza_id: row["machiaza_id"], oaza_cho: row["oaza_cho"], chome_number: row["chome_number"].presence&.to_i }
end
Town.upsert_all(towns, unique_by: %i[lg_code machiaza_id])

# 開発用仮データ
# id: citizen@example.com / neighbor@example.com / staff@example.com
# password: password
if Rails.env.development?
  town = ->(oaza_cho, chome_number = nil) { Town.find_by!(oaza_cho: oaza_cho, chome_number: chome_number) }
  all_towns = Town.order(:machiaza_id).to_a

  citizen = User.find_or_create_by!(email: "citizen@example.com") do |user|
    user.name = "テスト市民"
    user.nickname = "ねこ好き"
    user.password = "password"
  end

  neighbor = User.find_or_create_by!(email: "neighbor@example.com") do |user|
    user.name = "テスト市民2"
    user.nickname = "ご近所さん"
    user.password = "password"
  end

  User.find_or_create_by!(email: "staff@example.com") do |user|
    user.name = "テスト職員"
    user.role = "staff"
    user.password = "password"
  end

  sample_reports = [
    { town: town.("荒本北", 1), seen_at: 2.hours.ago, status: "pending", ear_tip: "none", description: "公園のベンチの下にいました",
      tags: { pattern: "茶トラ", coat_length: "短毛", age: "子猫", collar: "なし", condition: [ "やせている", "人なれしている" ] } },
    { town: town.("小阪", 1), seen_at: 1.day.ago, status: "approved", ear_tip: "left",
      tags: { pattern: "キジトラ", age: "成猫", condition: "怪我あり" } },
    { town: town.("長田", 2), seen_at: 3.days.ago, status: "rejected", ear_tip: "unknown", reject_reason: "写真から猫を確認できませんでした",
      tags: { pattern: "白", coat_length: "長毛" } },
    { town: town.("足代", 2), seen_at: nil, created_at: 4.days.ago, status: "pending", ear_tip: "unknown", tags: {} },
    { town: town.("瓢箪山町"), seen_at: 5.days.ago, status: "approved", ear_tip: "both",
      tags: { pattern: "三毛", age: "成猫", collar: "あり" } },
    { town: town.("荒本北", 3), seen_at: 7.days.ago, status: "approved", ear_tip: "right",
      tags: { pattern: "ハチワレ", coat_length: "短毛", age: "成猫", collar: "なし", condition: [ "怪我あり", "やせている", "人なれしている" ] } },
    { town: town.("小阪", 2), seen_at: 10.days.ago, status: "pending", ear_tip: "none",
      tags: { pattern: "黒", age: "子猫" } },
    { town: town.("長田", 1), seen_at: 14.days.ago, status: "rejected", ear_tip: "none", reject_reason: "飼い猫の可能性が高いため、対象外としました。",
      tags: { pattern: "サビ" } }
  ]

  patterns = %w[キジトラ 茶トラ サバトラ 黒 ハチワレ 三毛]
  30.times do |i|
    status = Report.statuses.keys[i % 3]
    sample_reports << { town: all_towns[(i * 17) % all_towns.size], seen_at: (15 + i).days.ago, status: status, ear_tip: "unknown",
                        reject_reason: ("写真がぶれていて確認できませんでした" if status == "rejected"),
                        tags: { pattern: patterns[i % patterns.size] } }
  end

  unless citizen.reports.exists?
    sample_reports.each do |attrs|
      report = citizen.reports.build(attrs.except(:tags))
      report.created_at ||= attrs[:seen_at]
      report.select_tags(attrs[:tags].flat_map { |category, names| Tag.where(category: category, name: names).ids }, source: "citizen")
      report.save!
    end
  end

  # 町別集計用の承認済み報告
  # 町名 => [手術済み, 未手術, 不明] の件数
  town_report_counts = {
    "荒本北" => [ 8, 5, 3 ],
    "小阪" => [ 11, 2, 1 ],
    "長田" => [ 2, 9, 2 ],
    "足代" => [ 5, 6, 0 ],
    "瓢箪山町" => [ 7, 1, 1 ],
    "吉田" => [ 0, 8, 0 ],
    "御厨" => [ 3, 3, 1 ],
    "若江本町" => [ 6, 0, 0 ],
    "岩田町" => [ 1, 3, 1 ],
    "上石切町" => [ 2, 1, 1 ],
    "友井" => [ 1, 2, 0 ],
    "永和" => [ 0, 0, 2 ]
  }

  unless neighbor.reports.exists?
    town_report_counts.each do |oaza_cho, counts|
      chomes = Town.where(oaza_cho: oaza_cho).to_a
      ear_tips = %w[left none unknown].zip(counts).flat_map { |ear_tip, count| [ ear_tip ] * count }
      ear_tips.each_with_index do |ear_tip, i|
        seen_at = (20 + i * 97 % 500).days.ago
        report = neighbor.reports.build(town: chomes[i % chomes.size], seen_at: seen_at, created_at: seen_at, status: "approved", ear_tip: ear_tip)
        report.select_tags(Tag.where(category: "pattern", name: patterns[i % patterns.size]).ids, source: "citizen")
        report.save!
      end
    end
  end

  # 市役所の周辺に散らばるように位置情報を付ける。GPSは4件に1件を記録なしにする
  Report.where(user: [ citizen, neighbor ], gps_latitude: nil).find_each do |report|
    report.reported_latitude ||= 34.6795 + (report.id % 5 - 2) * 0.001
    report.reported_longitude ||= 135.601 + (report.id % 7 - 3) * 0.001
    unless report.id % 4 == 3
      report.gps_latitude = report.reported_latitude + (report.id % 4) * 0.002
      report.gps_longitude = report.reported_longitude
    end
    report.save!
  end
end
