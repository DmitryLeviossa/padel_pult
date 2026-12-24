require "rails_helper"

RSpec.describe "Bracket telegram cards", type: :request do
  let(:owner) { create(:user) }
  let(:other_user) { create(:user) }
  let(:league) { create(:league, owner: owner) }
  let(:tournament) { create(:tournament, :active, league: league) }
  let(:bracket) { create(:bracket, tournament: tournament) }

  describe "POST /tournaments/:tournament_id/brackets/:id/send_to_telegram" do
    context "as owner" do
      before { sign_in owner }

      it "starts sending the card when telegram is configured" do
        create(:league_telegram_setting, league: league, chat_id: "-100555")
        allow(Thread).to receive(:new) { |&block| block.call }

        expect(SendTournamentCardJob).to receive(:perform_now).with(bracket.id)

        post send_to_telegram_tournament_bracket_path(tournament, bracket)

        expect(response).to redirect_to(tournament_path(tournament, anchor: "bracket-#{bracket.id}"))
        expect(flash[:notice]).to eq("Отправка в Telegram запущена.")
      end

      it "redirects with an alert when telegram is not configured" do
        expect(SendTournamentCardJob).not_to receive(:perform_now)

        post send_to_telegram_tournament_bracket_path(tournament, bracket)

        expect(response).to redirect_to(tournament_path(tournament))
        expect(flash[:alert]).to eq("Telegram не настроен для этой лиги.")
      end
    end

    context "as non-owner" do
      before { sign_in other_user }

      it "does not enqueue the job" do
        create(:league_telegram_setting, league: league, chat_id: "-100555")

        expect(SendTournamentCardJob).not_to receive(:perform_now)

        post send_to_telegram_tournament_bracket_path(tournament, bracket)

        expect(response).to redirect_to(tournament_path(tournament))
      end
    end
  end

  describe "GET /tournaments/:id" do
    it "shows the send icon to the owner next to the bracket name" do
      sign_in owner
      bracket

      get tournament_path(tournament)

      expect(response.body).to include("Отправить в Telegram")
      expect(response.body).to include(send_to_telegram_tournament_bracket_path(tournament, bracket))
    end

    it "hides the send icon from other users" do
      sign_in other_user
      bracket

      get tournament_path(tournament)

      expect(response.body).not_to include(send_to_telegram_tournament_bracket_path(tournament, bracket))
    end
  end

  describe "POST /tournaments/:id/send_cards_to_telegram" do
    context "as owner" do
      before { sign_in owner }

      it "starts batch sending when telegram is configured and brackets exist" do
        create(:league_telegram_setting, league: league, chat_id: "-100555")
        bracket
        allow(Thread).to receive(:new) { |&block| block.call }

        expect(SendTournamentCardsJob).to receive(:perform_now).with(tournament.id)

        post send_cards_to_telegram_tournament_path(tournament)

        expect(response).to redirect_to(tournament_path(tournament))
        expect(flash[:notice]).to eq("Отправка групп и сеток в Telegram запущена.")
      end

      it "redirects with an alert when telegram is not configured" do
        bracket

        expect(SendTournamentCardsJob).not_to receive(:perform_now)

        post send_cards_to_telegram_tournament_path(tournament)

        expect(response).to redirect_to(tournament_path(tournament))
        expect(flash[:alert]).to eq("Telegram не настроен для этой лиги.")
      end

      it "redirects with an alert when there are no brackets" do
        create(:league_telegram_setting, league: league, chat_id: "-100555")
        tournament.brackets.destroy_all

        expect(SendTournamentCardsJob).not_to receive(:perform_now)

        post send_cards_to_telegram_tournament_path(tournament)

        expect(response).to redirect_to(tournament_path(tournament))
        expect(flash[:alert]).to eq("В турнире пока нет групп или сеток для отправки.")
      end

      it "redirects with an alert when there are more than 10 images" do
        create(:league_telegram_setting, league: league, chat_id: "-100555")
        tournament.brackets.destroy_all
        (1..11).each do |group_number|
          Bracket.create!(
            tournament: tournament,
            bracket_type: "group",
            group_number: group_number,
            name: "Group #{group_number}",
            pairs_count: 4
          )
        end

        expect(SendTournamentCardsJob).not_to receive(:perform_now)

        post send_cards_to_telegram_tournament_path(tournament)

        expect(response).to redirect_to(tournament_path(tournament))
        expect(flash[:alert]).to eq("За один раз можно отправить не более 10 изображений.")
      end
    end

    context "as non-owner" do
      before { sign_in other_user }

      it "does not enqueue the batch job" do
        create(:league_telegram_setting, league: league, chat_id: "-100555")
        bracket

        expect(SendTournamentCardsJob).not_to receive(:perform_now)

        post send_cards_to_telegram_tournament_path(tournament)

        expect(response).to redirect_to(league_path(tournament.league))
      end
    end
  end

  describe "GET /tournaments/:id for batch button" do
    it "shows the batch send icon to the owner when brackets exist" do
      sign_in owner
      bracket

      get tournament_path(tournament)

      expect(response.body).to include("Отправить группы и сетки в Telegram")
      expect(response.body).to include(send_cards_to_telegram_tournament_path(tournament))
    end

    it "hides the batch send icon when there are no brackets" do
      sign_in owner
      tournament.brackets.destroy_all

      get tournament_path(tournament)

      expect(response.body).not_to include(send_cards_to_telegram_tournament_path(tournament))
    end

    it "hides the batch send icon from non-owner" do
      sign_in other_user
      bracket

      get tournament_path(tournament)

      expect(response.body).not_to include(send_cards_to_telegram_tournament_path(tournament))
    end
  end
end
