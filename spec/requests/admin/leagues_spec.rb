require "rails_helper"

RSpec.describe "Admin::Leagues", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let(:admin) { create(:user, id: 1) }
  let(:other) { create(:user) }
  let(:league) { create(:league) }

  describe "GET /admin/leagues" do
    context "as admin" do
      before { sign_in admin }

      it "shows a finance pie for tournaments created in the selected period" do
        travel_to(Time.zone.local(2026, 12, 14, 12)) do
          priced = create(:league, name: "Москва", owner: other, price: 2000, tournaments_quota: 5)
          create(:tournament, league: priced)
          older = create(:tournament, league: priced)
          older.update_column(:created_at, Time.zone.local(2026, 11, 10, 12))

          get admin_leagues_path(tab: "statistics", period: "current_month")
        end

        expect(response).to have_http_status(:ok)
        expect(response.body).to include("Статистика")
        expect(response.body).to include("Москва")
        expect(response.body).to include("finance-pie")
        expect(response.body).to include("2 000 ₽")
        expect(response.body).to include("1 турнир")
        expect(response.body).not_to include("4 000 ₽")
      end

      it "shows bot requests in the Бот tab with pagination by 100 rows" do
        older_request = create(:telegram_bot_request, action: TelegramBotRequest::ACTION_HELP, message_text: "/help", username: "very_old_user", requested_at: 3.hours.ago)
        newest_request = create(
          :telegram_bot_request,
          action: TelegramBotRequest::ACTION_START,
          message_text: "/start",
          username: "new_user",
          first_name: "Ivan",
          last_name: "Petrov",
          requested_at: 1.hour.ago
        )
        create_list(:telegram_bot_request, 100, requested_at: 2.hours.ago)

        get admin_leagues_path(tab: "bot")

        expect(response).to have_http_status(:ok)
        expect(response.body).to include("Бот")
        expect(response.body).to include([newest_request.first_name, newest_request.last_name].join(" "))
        expect(response.body).to include("@#{newest_request.username}")
        expect(response.body).not_to include(older_request.username)
        expect(response.body).not_to include("Chat ID")
        expect(response.body).not_to include("User ID")
        expect(response.body).to include("Страница 1 из 2")
      end

      it "shows next page of bot requests when bot_page is passed" do
        oldest_request = create(:telegram_bot_request, action: TelegramBotRequest::ACTION_HELP, message_text: "/help", username: "oldest_user", requested_at: 3.hours.ago)
        create_list(:telegram_bot_request, 100, requested_at: 2.hours.ago)

        get admin_leagues_path(tab: "bot", bot_page: 2)

        expect(response).to have_http_status(:ok)
        expect(response.body).to include(oldest_request.username)
        expect(response.body).to include("Страница 2 из 2")
      end
    end

    context "as non-admin" do
      before { sign_in other }

      it "redirects to root" do
        get admin_leagues_path
        expect(response).to redirect_to(root_path)
      end
    end
  end

  describe "PATCH /admin/leagues/:id" do
    context "as admin" do
      before { sign_in admin }

      it "updates tournaments_quota and returns 204" do
        patch admin_league_path(league), params: { league: { tournaments_quota: 10 } }
        expect(response).to have_http_status(:no_content)
        expect(league.reload.tournaments_quota).to eq(10)
      end

      it "returns 422 for negative quota" do
        patch admin_league_path(league), params: { league: { tournaments_quota: -1 } }
        expect(response).to have_http_status(:unprocessable_entity)
      end

      it "allows quota of 0" do
        patch admin_league_path(league), params: { league: { tournaments_quota: 0 } }
        expect(response).to have_http_status(:no_content)
        expect(league.reload.tournaments_quota).to eq(0)
      end

      it "updates price and returns 204" do
        patch admin_league_path(league), params: { league: { price: 2500 } }
        expect(response).to have_http_status(:no_content)
        expect(league.reload.price).to eq(2500)
      end

      it "returns 422 for negative price" do
        patch admin_league_path(league), params: { league: { price: -1 } }
        expect(response).to have_http_status(:unprocessable_entity)
      end
    end

    context "as non-admin" do
      before { sign_in other }

      it "redirects to root" do
        patch admin_league_path(league), params: { league: { tournaments_quota: 10 } }
        expect(response).to redirect_to(root_path)
      end
    end

    context "as guest" do
      it "redirects to sign in" do
        patch admin_league_path(league), params: { league: { tournaments_quota: 10 } }
        expect(response).to redirect_to(new_user_session_path)
      end
    end
  end

  describe "DELETE /admin/leagues/clear_bot_requests" do
    context "as admin" do
      before { sign_in admin }

      it "deletes all bot request logs and redirects to the bot tab" do
        create_list(:telegram_bot_request, 3)

        expect do
          delete clear_bot_requests_admin_leagues_path
        end.to change(TelegramBotRequest, :count).from(3).to(0)

        expect(response).to redirect_to(admin_leagues_path(tab: "bot"))
      end
    end

    context "as non-admin" do
      before { sign_in other }

      it "redirects to root and does not delete logs" do
        create_list(:telegram_bot_request, 2)

        expect do
          delete clear_bot_requests_admin_leagues_path
        end.not_to change(TelegramBotRequest, :count)

        expect(response).to redirect_to(root_path)
      end
    end

    context "as guest" do
      it "redirects to sign in and does not delete logs" do
        create_list(:telegram_bot_request, 2)

        expect do
          delete clear_bot_requests_admin_leagues_path
        end.not_to change(TelegramBotRequest, :count)

        expect(response).to redirect_to(new_user_session_path)
      end
    end
  end

  describe "DELETE /admin/leagues/bot_requests/:id" do
    context "as admin" do
      before { sign_in admin }

      it "deletes one bot request log and keeps other logs" do
        request_to_delete = create(:telegram_bot_request)
        request_to_keep = create(:telegram_bot_request)

        expect do
          delete bot_request_admin_leagues_path(request_to_delete, tab: "bot", bot_page: 2)
        end.to change(TelegramBotRequest, :count).from(2).to(1)

        expect(TelegramBotRequest.exists?(request_to_delete.id)).to be(false)
        expect(TelegramBotRequest.exists?(request_to_keep.id)).to be(true)
        expect(response).to redirect_to(admin_leagues_path(tab: "bot", bot_page: "2"))
      end

      it "redirects with alert when log is not found" do
        delete bot_request_admin_leagues_path(id: 999_999, tab: "bot")

        expect(response).to redirect_to(admin_leagues_path(tab: "bot"))
      end
    end

    context "as non-admin" do
      before { sign_in other }

      it "redirects to root and does not delete logs" do
        request_to_delete = create(:telegram_bot_request)

        expect do
          delete bot_request_admin_leagues_path(request_to_delete)
        end.not_to change(TelegramBotRequest, :count)

        expect(response).to redirect_to(root_path)
      end
    end

    context "as guest" do
      it "redirects to sign in and does not delete logs" do
        request_to_delete = create(:telegram_bot_request)

        expect do
          delete bot_request_admin_leagues_path(request_to_delete)
        end.not_to change(TelegramBotRequest, :count)

        expect(response).to redirect_to(new_user_session_path)
      end
    end
  end
end
