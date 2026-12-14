class AddOnlinePageSettingsToTournaments < ActiveRecord::Migration[8.0]
  def change
    add_column :tournaments, :online_slide_interval, :integer, null: false, default: 10
    add_column :tournaments, :online_slides, :jsonb, null: false, default: {}
  end
end
