require "rails_helper"

RSpec.describe "TelegramWebhooks", type: :request do
  describe "POST /telegram/webhook" do
    it "responds to /start with short info and app link" do
      expect(TelegramBotService).to receive(:send_message) do |chat_id:, text:, thread_id: nil|
        expect(chat_id).to eq("12345")
        expect(thread_id).to be_nil
        expect(text).to include("Привет! Я бот ПАДЕЛ Пульт.")
        expect(text).to include("Приложение: http://localhost:3000")
      end

      post "/telegram/webhook", params: {
        message: {
          chat: { id: "12345" },
          text: "/start"
        }
      }, as: :json

      expect(response).to have_http_status(:ok)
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

    it "does not respond for unknown commands" do
      expect(TelegramBotService).not_to receive(:send_message)

      post "/telegram/webhook", params: {
        message: {
          chat: { id: "12345" },
          text: "/unknown"
        }
      }, as: :json

      expect(response).to have_http_status(:ok)
    end
  end
end
