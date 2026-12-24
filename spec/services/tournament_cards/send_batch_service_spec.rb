require "rails_helper"

RSpec.describe TournamentCards::SendBatchService do
  describe "#call" do
    let(:league) { create(:league) }
    let(:tournament) { create(:tournament, :active, league: league, type: :mixed, groups_count: 2, pairs_to_bracket: 1, max_participants: 8) }

    before do
      create(:league_telegram_setting, league: league, chat_id: "-100777", match_results_thread_id: "42")
    end

    it "sends all generated cards in one media group" do
      tournament.brackets.destroy_all
      group = create(:bracket, tournament: tournament, bracket_type: "group", group_number: 1)
      main = create(:bracket, tournament: tournament, bracket_type: "bracket", group_number: 0)
      extra = create(:bracket, tournament: tournament, bracket_type: "loser_bracket", group_number: 0)

      allow(TournamentCards::ImageService).to receive(:new).and_wrap_original do |original, bracket|
        instance = original.call(bracket)
        fake_path = Rails.root.join("tmp", "batch_#{bracket.id}.png").to_s
        File.binwrite(fake_path, "png")
        allow(instance).to receive(:call).and_return(fake_path)
        instance
      end

      expect(TelegramBotService).to receive(:send_media_group) do |chat_id:, thread_id:, image_paths:, caption:|
        expect(chat_id).to eq("-100777")
        expect(thread_id).to eq("42")
        expect(image_paths).to eq(
          [
            Rails.root.join("tmp", "batch_#{group.id}.png").to_s,
            Rails.root.join("tmp", "batch_#{main.id}.png").to_s,
            Rails.root.join("tmp", "batch_#{extra.id}.png").to_s
          ]
        )
        expect(caption).to include(tournament.name)
      end

      result = described_class.new(tournament).call
      expect(result).to be(true)
    end

    it "returns false when telegram is not configured" do
      league.league_telegram_setting.destroy!
      tournament.brackets.destroy_all
      create(:bracket, tournament: tournament, bracket_type: "group", group_number: 1)

      expect(TelegramBotService).not_to receive(:send_media_group)
      expect(described_class.new(tournament).call).to be(false)
    end
  end
end
