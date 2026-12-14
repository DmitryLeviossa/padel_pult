class AddPriceToLeagues < ActiveRecord::Migration[8.0]
  def change
    add_column :leagues, :price, :integer, default: 1000, null: false
  end
end
