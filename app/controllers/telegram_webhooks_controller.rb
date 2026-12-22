class TelegramWebhooksController < ActionController::Base
  skip_forgery_protection

  def create
    chat_id = params.dig(:message, :chat, :id)
    message_text = params.dig(:message, :text).to_s.strip

    if chat_id.present? && start_command?(message_text)
      TelegramBotService.send_message(chat_id: chat_id, text: start_message)
    end

    head :ok
  end

  private

  def start_command?(message_text)
    message_text.match?(/\A\/start(?:@\w+)?\b/)
  end

  def start_message
    [
      "Привет! Я бот ПАДЕЛ Пульт.",
      "Публикую результаты матчей и помогаю быстро перейти в приложение.",
      "Приложение: #{application_url}"
    ].join("\n")
  end

  def application_url
    host = ENV["APP_HOST"].presence || "localhost:3000"
    protocol = Rails.env.production? ? "https" : "http"

    "#{protocol}://#{host}"
  end
end
