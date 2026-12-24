require "rails_helper"

RSpec.describe TournamentCards::ImageService do
  let(:league) { create(:league) }

  def png?(path)
    File.binread(path, 8) == "\x89PNG\r\n\x1A\n".b
  end

  describe "group card" do
    let(:tournament) do
      create(:tournament, :registration, type: :mixed, league: league, groups_count: 2, pairs_to_bracket: 2, max_participants: 8)
    end

    before do
      tournament.brackets.destroy_all
      4.times do
        lu1 = create(:league_user, league: league)
        lu2 = create(:league_user, league: league)
        create(:pair, tournament: tournament, player1: lu1, player2: lu2)
      end
      Tournaments::Matches::MixedGenerator.new(tournament).call
    end

    it "draws a PNG for a group" do
      bracket = tournament.brackets.find_by!(bracket_type: :group_stage, group_number: 1)
      path = described_class.new(bracket).call

      expect(File.exist?(path)).to be true
      expect(png?(path)).to be true
      expect(File.size(path)).to be > 1000
    ensure
      FileUtils.rm_f(path) if path
    end
  end

  describe "bracket card" do
    let(:tournament) { create(:tournament, :registration, type: :olympic, league: league, max_participants: 8) }

    before do
      tournament.brackets.destroy_all
      4.times do
        lu1 = create(:league_user, league: league)
        lu2 = create(:league_user, league: league)
        create(:pair, tournament: tournament, player1: lu1, player2: lu2)
      end
      Tournaments::Matches::OlympicGenerator.new(tournament).call
    end

    it "draws a PNG for a bracket" do
      bracket = tournament.brackets.find_by!(bracket_type: :bracket, group_number: 0)
      path = described_class.new(bracket).call

      expect(File.exist?(path)).to be true
      expect(png?(path)).to be true
      expect(File.size(path)).to be > 1000
    ensure
      FileUtils.rm_f(path) if path
    end
  end
end
