class CreateTelegramBotRequests < ActiveRecord::Migration[8.0]
  def change
    create_table :telegram_bot_requests do |t|
      t.string :chat_id
      t.string :thread_id
      t.string :telegram_user_id
      t.string :username
      t.string :first_name
      t.string :last_name
      t.string :language_code
      t.boolean :is_bot, null: false, default: false
      t.string :action, null: false
      t.text :message_text
      t.datetime :requested_at, null: false
      t.jsonb :payload, null: false, default: {}

      t.timestamps
    end

    add_index :telegram_bot_requests, :requested_at
    add_index :telegram_bot_requests, :action
    add_index :telegram_bot_requests, :chat_id
    add_index :telegram_bot_requests, :telegram_user_id
  end
end
