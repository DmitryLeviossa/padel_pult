class RemoveAnnouncesThreadIdFromLeagueTelegramSettings < ActiveRecord::Migration[8.0]
  def up
    remove_column :league_telegram_settings, :announces_thread_id, :string
  end

  def down
    add_column :league_telegram_settings, :announces_thread_id, :string
  end
end
