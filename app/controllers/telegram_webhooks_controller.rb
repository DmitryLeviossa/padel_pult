class TelegramWebhooksController < ActionController::Base
  skip_forgery_protection

  def create
    chat_id = params.dig(:message, :chat, :id)
    message_text = params.dig(:message, :text).to_s.strip

    if chat_id.present?
      message = response_message_for(message_text)
      TelegramBotService.send_message(chat_id: chat_id, text: message) if message.present?
    end

    head :ok
  end

  private

  def response_message_for(message_text)
    return start_message if start_command?(message_text)
    return help_message if help_command?(message_text)
  end

  def start_command?(message_text)
    message_text.match?(/\A\/start(?:@\w+)?\b/)
  end

  def help_command?(message_text)
    message_text.match?(/\A\/help(?:@\w+)?\b/)
  end

  def start_message
    [
      "Привет! Я бот ПАДЕЛ Пульт.",
      "Публикую результаты матчей и помогаю быстро перейти в приложение.",
      "Приложение: #{application_url}"
    ].join("\n")
  end

  def help_message
    [
      "По всем вопросам обращайтесь:",
      support_contact_link
    ].join("\n")
  end

  def support_contact_link
    contact = ENV["TELEGRAM_SUPPORT_CONTACT"].presence || "@dmitry_vladimirovich_gusev"
    contact.start_with?("@") ? "https://t.me/#{contact.delete_prefix('@')}" : contact
  end

  def application_url
    host = ENV["APP_HOST"].presence || "localhost:3000"
    protocol = Rails.env.production? ? "https" : "http"

    "#{protocol}://#{host}"
  end
end
