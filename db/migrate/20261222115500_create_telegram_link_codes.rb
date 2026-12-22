class CreateTelegramLinkCodes < ActiveRecord::Migration[8.0]
  def change
    create_table :telegram_link_codes do |t|
      t.references :league, null: false, foreign_key: true
      t.string :purpose, null: false
      t.string :code, null: false
      t.datetime :expires_at, null: false
      t.datetime :used_at

      t.timestamps
    end

    add_index :telegram_link_codes, :code, unique: true
    add_index :telegram_link_codes, [:league_id, :purpose, :used_at, :expires_at], name: "idx_tg_link_codes_active_lookup"
  end
end
