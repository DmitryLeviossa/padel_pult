# == Schema Information
#
# Table name: league_telegram_settings
#
#  id                      :bigint           not null, primary key
#  created_at              :datetime         not null
#  updated_at              :datetime         not null
#  announces_thread_id     :string
#  chat_id                 :string
#  league_id               :bigint           not null
#  match_results_thread_id :string
#
# Indexes
#
#  index_league_telegram_settings_on_chat_id    (chat_id) UNIQUE
#  index_league_telegram_settings_on_league_id  (league_id) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (league_id => leagues.id)
#
class LeagueTelegramSetting < ApplicationRecord
  belongs_to :league

  validates :league_id, uniqueness: { message: "уже имеет настройки Telegram" }
  validates :chat_id, uniqueness: { allow_blank: true, message: "уже используется другой лигой" }

  before_validation :normalize_chat_id

  private

  def normalize_chat_id
    self.chat_id = chat_id.to_s.strip.presence
  end
end
