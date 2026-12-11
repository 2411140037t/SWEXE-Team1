module Staff::TownHelper
  # 集計の区分 => [表示名, 色]
  def summary_categories
    {
      treated: [ "手術済み", "bg-lime-500 text-white" ],
      untreated: [ "未手術", "bg-rose-500 text-white" ],
      unknown: [ "不明", "bg-taupe-200" ]
    }
  end
end
