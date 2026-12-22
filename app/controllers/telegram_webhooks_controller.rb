class TelegramWebhooksController < ActionController::Base
  skip_forgery_protection

  def create
    chat_id = params.dig(:message, :chat, :id).to_s
    message_text = params.dig(:message, :text).to_s.strip
    thread_id = params.dig(:message, :message_thread_id).to_s.presence

    if chat_id.present?
      message = response_message_for(message_text, chat_id: chat_id, thread_id: thread_id)
      TelegramBotService.send_message(chat_id: chat_id, text: message) if message.present?
    end

    head :ok
  end

  private

  def response_message_for(message_text, chat_id:, thread_id:)
    return start_message if start_command?(message_text)
    return help_message if help_command?(message_text)
    return link_chat_message(message_text, chat_id: chat_id, thread_id: thread_id) if link_chat_command?(message_text)
  end

  def start_command?(message_text)
    message_text.match?(/\A\/start(?:@\w+)?\b/)
  end

  def help_command?(message_text)
    message_text.match?(/\A\/help(?:@\w+)?\b/)
  end

  def link_chat_command?(message_text)
    message_text.match?(/\A\/link(?:@\w+)?\s+[A-Za-z0-9]+\b/)
  end

  def start_message
    [
      "Привет! Я бот ПАДЕЛ Пульт (@padel_pult_bot).",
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

  def link_chat_message(message_text, chat_id:, thread_id:)
    code = command_code(message_text)
    link_code = TelegramLinkCode.find_active(code: code, purpose: TelegramLinkCode::PURPOSE_CHAT)
    return "Код не найден или уже истёк. Сгенерируйте новый код в настройках лиги." unless link_code

    setting = link_code.league.league_telegram_setting || link_code.league.build_league_telegram_setting
    setting.chat_id = chat_id
    setting.match_results_thread_id = thread_id if thread_id.present?

    if setting.save
      link_code.update!(used_at: Time.current)
      if thread_id.present?
        "✅ Чат и ветка результатов привязаны к лиге «#{link_code.league.name}»."
      else
        "✅ Чат привязан к лиге «#{link_code.league.name}»."
      end
    else
      setting.errors.full_messages.to_sentence.presence || "Не удалось привязать чат."
    end
  end

  def command_code(message_text)
    message_text.split.last.to_s.strip
  end

  def application_url
    host = ENV["APP_HOST"].presence || "localhost:3000"
    protocol = Rails.env.production? ? "https" : "http"

    "#{protocol}://#{host}"
  end
end
