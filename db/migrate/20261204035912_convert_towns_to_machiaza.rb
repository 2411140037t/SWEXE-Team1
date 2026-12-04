class ConvertTownsToMachiaza < ActiveRecord::Migration[8.1]
  def change
    rename_column :towns, :name, :oaza_cho
    change_column_null :towns, :oaza_cho, false
    add_column :towns, :lg_code, :string, null: false
    add_column :towns, :machiaza_id, :string, null: false
    add_column :towns, :chome_number, :integer
    add_index :towns, %i[lg_code machiaza_id], unique: true
  end
end
