class AddUniqueIndexOnChatIdToLeagueTelegramSettings < ActiveRecord::Migration[8.0]
  def up
    execute <<~SQL
      UPDATE league_telegram_settings
      SET chat_id = NULLIF(BTRIM(chat_id), '')
      WHERE chat_id IS NOT NULL
    SQL

    execute <<~SQL
      UPDATE league_telegram_settings AS later
      SET chat_id = NULL
      FROM league_telegram_settings AS earlier
      WHERE later.chat_id IS NOT NULL
        AND later.chat_id = earlier.chat_id
        AND later.id > earlier.id
    SQL

    add_index :league_telegram_settings, :chat_id, unique: true
  end

  def down
    remove_index :league_telegram_settings, :chat_id
  end
end
