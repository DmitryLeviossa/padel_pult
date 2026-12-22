# == Schema Information
#
# Table name: telegram_bot_requests
#
#  id               :bigint           not null, primary key
#  action           :string           not null
#  first_name       :string
#  is_bot           :boolean          default(FALSE), not null
#  language_code    :string
#  last_name        :string
#  message_text     :text
#  payload          :jsonb            not null
#  requested_at     :datetime         not null
#  username         :string
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#  chat_id          :string
#  telegram_user_id :string
#  thread_id        :string
#
# Indexes
#
#  index_telegram_bot_requests_on_action            (action)
#  index_telegram_bot_requests_on_chat_id           (chat_id)
#  index_telegram_bot_requests_on_requested_at      (requested_at)
#  index_telegram_bot_requests_on_telegram_user_id  (telegram_user_id)
#
class TelegramBotRequest < ApplicationRecord
  ACTION_START = "start".freeze
  ACTION_HELP = "help".freeze
  ACTION_LINK_CHAT = "link_chat".freeze
  ACTION_UNKNOWN = "unknown".freeze

  ACTIONS = [
    ACTION_START,
    ACTION_HELP,
    ACTION_LINK_CHAT,
    ACTION_UNKNOWN
  ].freeze

  validates :action, presence: true, inclusion: { in: ACTIONS }
  validates :requested_at, presence: true

  def display_user_name
    [first_name, last_name].compact_blank.join(" ").presence || username_handle || "—"
  end

  def username_handle
    return if username.blank?

    "@#{username}"
  end
end
