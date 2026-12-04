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

# 開発用仮データ
# id: citizen@example.com
# password: password
if Rails.env.development?
  towns = %w[荒本 小阪 長田 布施 瓢箪山].index_with { |name| Town.find_or_create_by!(name: name) }

  citizen = User.find_or_create_by!(email: "citizen@example.com") do |user|
    user.name = "テスト市民"
    user.nickname = "ねこ好き"
    user.password = "password"
  end

  sample_reports = [
    { town: "荒本", seen_at: 2.hours.ago, status: "pending", ear_tip: "none", description: "公園のベンチの下にいました",
      tags: { pattern: "茶トラ", coat_length: "短毛", age: "子猫", collar: "なし", condition: [ "やせている", "人なれしている" ] } },
    { town: "小阪", seen_at: 1.day.ago, status: "approved", ear_tip: "left",
      tags: { pattern: "キジトラ", age: "成猫", condition: "怪我あり" } },
    { town: "長田", seen_at: 3.days.ago, status: "rejected", ear_tip: "unknown", reject_reason: "写真から猫を確認できませんでした",
      tags: { pattern: "白", coat_length: "長毛" } },
    { town: "布施", seen_at: nil, created_at: 4.days.ago, status: "pending", ear_tip: "unknown", tags: {} },
    { town: "瓢箪山", seen_at: 5.days.ago, status: "approved", ear_tip: "both",
      tags: { pattern: "三毛", age: "成猫", collar: "あり" } },
    { town: "荒本", seen_at: 7.days.ago, status: "approved", ear_tip: "right",
      tags: { pattern: "ハチワレ", coat_length: "短毛", age: "成猫", collar: "なし", condition: [ "怪我あり", "やせている", "人なれしている" ] } },
    { town: "小阪", seen_at: 10.days.ago, status: "pending", ear_tip: "none",
      tags: { pattern: "黒", age: "子猫" } },
    { town: "長田", seen_at: 14.days.ago, status: "rejected", ear_tip: "none", reject_reason: "同じ猫の報告が重複しています",
      tags: { pattern: "サビ" } }
  ]

  patterns = %w[キジトラ 茶トラ サバトラ 黒 ハチワレ 三毛]
  30.times do |i|
    status = Report.statuses.keys[i % 3]
    sample_reports << { town: towns.keys[i % towns.size], seen_at: (15 + i).days.ago, status: status, ear_tip: "unknown",
                        reject_reason: ("写真がぶれていて確認できませんでした" if status == "rejected"),
                        tags: { pattern: patterns[i % patterns.size] } }
  end

  unless citizen.reports.exists?
    sample_reports.each do |attrs|
      report = citizen.reports.build(attrs.except(:town, :tags))
      report.town = towns.fetch(attrs[:town])
      report.created_at ||= attrs[:seen_at]
      report.select_tags(attrs[:tags].flat_map { |category, names| Tag.where(category: category, name: names).ids }, source: "citizen")
      report.save!
    end
  end
end
