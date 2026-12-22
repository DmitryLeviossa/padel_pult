require "rails_helper"

RSpec.describe "TelegramWebhooks", type: :request do
  describe "POST /telegram/webhook" do
    it "responds to /start with short info and app link" do
      expect(TelegramBotService).to receive(:send_message) do |chat_id:, text:, thread_id: nil|
        expect(chat_id).to eq("12345")
        expect(thread_id).to be_nil
        expect(text).to include("Привет! Я бот ПАДЕЛ Пульт")
        expect(text).to include("Приложение: http://localhost:3000")
      end

      post "/telegram/webhook", params: {
        message: {
          chat: { id: "12345" },
          text: "/start",
          from: {
            id: 777,
            username: "padel_user",
            first_name: "Ivan",
            last_name: "Petrov",
            language_code: "ru",
            is_bot: false
          }
        }
      }, as: :json

      expect(response).to have_http_status(:ok)

      request_log = TelegramBotRequest.order(:id).last
      expect(request_log).to be_present
      expect(request_log.action).to eq(TelegramBotRequest::ACTION_START)
      expect(request_log.chat_id).to eq("12345")
      expect(request_log.telegram_user_id).to eq("777")
      expect(request_log.username).to eq("padel_user")
      expect(request_log.first_name).to eq("Ivan")
      expect(request_log.last_name).to eq("Petrov")
      expect(request_log.language_code).to eq("ru")
      expect(request_log.message_text).to eq("/start")
      expect(request_log.requested_at.in_time_zone("Moscow").utc_offset).to eq(3.hours)
    end

    it "responds to /help with support contact" do
      expect(TelegramBotService).to receive(:send_message) do |chat_id:, text:, thread_id: nil|
        expect(chat_id).to eq("12345")
        expect(thread_id).to be_nil
        expect(text).to include("По всем вопросам обращайтесь:")
        expect(text).to include("https://t.me/dmitry_vladimirovich_gusev")
      end

      post "/telegram/webhook", params: {
        message: {
          chat: { id: "12345" },
          text: "/help"
        }
      }, as: :json

      expect(response).to have_http_status(:ok)
    end

    it "binds chat_id from /link command" do
      league = create(:league, name: "Тестовая лига")
      link_code = create(:telegram_link_code, league: league, purpose: TelegramLinkCode::PURPOSE_CHAT, code: "LINK1234", expires_at: 10.minutes.from_now)

      expect(TelegramBotService).to receive(:send_message) do |chat_id:, text:, thread_id: nil|
        expect(chat_id).to eq("12345")
        expect(thread_id).to be_nil
        expect(text).to include("Чат привязан к лиге «Тестовая лига»")
      end

      post "/telegram/webhook", params: {
        message: {
          chat: { id: "12345" },
          text: "/link LINK1234"
        }
      }, as: :json

      expect(response).to have_http_status(:ok)
      expect(league.reload.league_telegram_setting.chat_id).to eq("12345")
      expect(link_code.reload.used_at).to be_present
    end

    it "binds match_results_thread_id from /link command in topic" do
      league = create(:league, name: "Тестовая лига")
      link_code = create(:telegram_link_code, league: league, purpose: TelegramLinkCode::PURPOSE_CHAT, code: "THREAD123", expires_at: 10.minutes.from_now)

      expect(TelegramBotService).to receive(:send_message) do |chat_id:, text:, thread_id: nil|
        expect(chat_id).to eq("12345")
        expect(thread_id).to be_nil
        expect(text).to include("Чат и ветка результатов привязаны")
      end

      post "/telegram/webhook", params: {
        message: {
          chat: { id: "12345" },
          message_thread_id: "77",
          text: "/link THREAD123"
        }
      }, as: :json

      expect(response).to have_http_status(:ok)
      expect(league.reload.league_telegram_setting.chat_id).to eq("12345")
      expect(league.reload.league_telegram_setting.match_results_thread_id).to eq("77")
      expect(link_code.reload.used_at).to be_present
    end

    it "clears existing match_results_thread_id when /link is sent outside topic" do
      league = create(:league)
      create(:league_telegram_setting, league: league, chat_id: "12345", match_results_thread_id: "77")
      link_code = create(:telegram_link_code, league: league, purpose: TelegramLinkCode::PURPOSE_CHAT, code: "THREAD123", expires_at: 10.minutes.from_now)

      expect(TelegramBotService).to receive(:send_message) do |chat_id:, text:, thread_id: nil|
        expect(chat_id).to eq("12345")
        expect(thread_id).to be_nil
        expect(text).to include("Чат привязан")
      end

      post "/telegram/webhook", params: {
        message: {
          chat: { id: "12345" },
          text: "/link THREAD123"
        }
      }, as: :json

      expect(response).to have_http_status(:ok)
      expect(league.reload.league_telegram_setting.chat_id).to eq("12345")
      expect(league.reload.league_telegram_setting.match_results_thread_id).to be_nil
      expect(link_code.reload.used_at).to be_present
    end

    it "does not respond for unknown commands" do
      expect(TelegramBotService).not_to receive(:send_message)

      post "/telegram/webhook", params: {
        message: {
          chat: { id: "12345" },
          text: "/unknown"
        }
      }, as: :json

      expect(response).to have_http_status(:ok)
      expect(TelegramBotRequest.order(:id).last.action).to eq(TelegramBotRequest::ACTION_UNKNOWN)
    end
  end
end
