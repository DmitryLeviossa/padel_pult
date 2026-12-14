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
end
