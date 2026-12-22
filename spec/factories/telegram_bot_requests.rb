FactoryBot.define do
  factory :telegram_bot_request do
    sequence(:chat_id) { |n| "chat-#{n}" }
    sequence(:telegram_user_id) { |n| "tg-user-#{n}" }
    sequence(:username) { |n| "user#{n}" }
    first_name { "Ivan" }
    last_name { "Petrov" }
    language_code { "ru" }
    is_bot { false }
    action { TelegramBotRequest::ACTION_UNKNOWN }
    message_text { "/unknown" }
    requested_at { Time.current }
    payload { { message: { text: "/unknown" } } }
  end
end
