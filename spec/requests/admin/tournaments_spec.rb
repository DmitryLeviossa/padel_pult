require "rails_helper"

RSpec.describe "Admin tournaments", type: :request do
  let!(:admin) { create(:user, id: 1) }
  let(:other) { create(:user) }
  let(:league) { create(:league, name: "Москва", owner: other, tournaments_quota: 5) }
  let(:other_league) { create(:league, name: "Казань", tournaments_quota: 5) }
  let!(:tournament) { create(:tournament, league: league, name: "Весенний кубок") }
  let!(:other_tournament) { create(:tournament, league: other_league, name: "Осенний кубок") }

  describe "GET /admin/leagues?tab=tournaments" do
    context "as admin" do
      before { sign_in admin }

      it "lists tournaments" do
        get admin_leagues_path(tab: "tournaments")

        expect(response).to have_http_status(:ok)
        expect(response.body).to include("Турниры")
        expect(response.body).to include("Весенний кубок")
        expect(response.body).to include("Осенний кубок")
        expect(response.body).to include("Москва")
        expect(response.body).to include("Казань")
      end

      it "filters by tournament id" do
        get admin_leagues_path(tab: "tournaments", tournament_id: tournament.id)

        expect(response).to have_http_status(:ok)
        expect(response.body).to include("Весенний кубок")
        expect(response.body).not_to include("Осенний кубок")
      end

      it "filters by league" do
        get admin_leagues_path(tab: "tournaments", league_id: other_league.id)

        expect(response).to have_http_status(:ok)
        expect(response.body).to include("Осенний кубок")
        expect(response.body).not_to include("Весенний кубок")
      end

      it "filters by status" do
        tournament.update_column(:status, "active")
        other_tournament.update_column(:status, "draft")

        get admin_leagues_path(tab: "tournaments", tournament_status: "active")

        expect(response).to have_http_status(:ok)
        expect(response.body).to include("Весенний кубок")
        expect(response.body).not_to include("Осенний кубок")
      end
    end

    context "as non-admin" do
      before { sign_in other }

      it "redirects to root" do
        get admin_leagues_path(tab: "tournaments")
        expect(response).to redirect_to(root_path)
      end
    end
  end

  describe "PATCH /admin/tournaments/:id" do
    context "as admin" do
      before { sign_in admin }

      it "changes status without running the completion flow" do
        patch admin_tournament_path(tournament), params: { tournament: { status: "completed" } }

        expect(response).to have_http_status(:no_content)
        expect(tournament.reload).to be_completed
        expect(tournament.pairs).to be_empty
      end

      it "returns 422 for an unknown status" do
        patch admin_tournament_path(tournament), params: { tournament: { status: "archived" } }

        expect(response).to have_http_status(:unprocessable_entity)
        expect(tournament.reload).to be_draft
      end
    end

    context "as non-admin" do
      before { sign_in other }

      it "redirects to root" do
        patch admin_tournament_path(tournament), params: { tournament: { status: "active" } }
        expect(response).to redirect_to(root_path)
        expect(tournament.reload).to be_draft
      end
    end

    context "as guest" do
      it "redirects to sign in" do
        patch admin_tournament_path(tournament), params: { tournament: { status: "active" } }
        expect(response).to redirect_to(new_user_session_path)
      end
    end
  end
end
