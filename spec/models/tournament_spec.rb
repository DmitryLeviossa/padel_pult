# == Schema Information
#
# Table name: tournaments
#
#  id                             :bigint           not null, primary key
#  description                    :text
#  end_date                       :datetime         not null
#  groups_count                   :integer
#  loser_bracket                  :boolean          default(FALSE), not null
#  max_participants               :integer          default(16), not null
#  name                           :string           not null
#  online_slide_interval          :integer          default(10), not null
#  online_slides                  :jsonb            not null
#  pairs_to_bracket               :integer
#  placement_points               :jsonb            not null
#  ranking_method                 :string           default("score_delta"), not null
#  rounds_count                   :integer
#  send_match_results_to_telegram :boolean          default(TRUE), not null
#  start_date                     :datetime         not null
#  status                         :string           default("draft"), not null
#  type                           :string           default("olympic"), not null
#  created_at                     :datetime         not null
#  updated_at                     :datetime         not null
#  club_id                        :bigint
#  league_id                      :bigint           not null
#
# Indexes
#
#  index_tournaments_on_club_id    (club_id)
#  index_tournaments_on_league_id  (league_id)
#
# Foreign Keys
#
#  fk_rails_...  (club_id => clubs.id)
#  fk_rails_...  (league_id => leagues.id)
#
require "rails_helper"

RSpec.describe Tournament, type: :model do
  describe "online page settings" do
    it "defaults the slide interval to 10 seconds and shows every slide" do
      tournament = build(:tournament)

      expect(tournament.online_slide_interval).to eq(10)
      expect(tournament.online_slide_interval_ms).to eq(10_000)
      expect(tournament.online_slide_enabled?(:main_bracket)).to be(true)
    end

    it "stores checkbox values and hides a disabled slide" do
      tournament = build(:tournament)
      tournament.online_slides = { "standings" => "0", "rounds" => "1", "unknown" => "1" }

      expect(tournament.online_slides).to eq("standings" => false, "rounds" => true)
      expect(tournament.online_slide_enabled?(:standings)).to be(false)
      expect(tournament.online_slide_enabled?(:groups)).to be(true)
    end

    it "rejects an interval outside 5..120" do
      tournament = build(:tournament, online_slide_interval: 2)

      expect(tournament).not_to be_valid
      expect(tournament.errors[:online_slide_interval]).to be_present
    end

    it "offers only the slides that exist for the tournament type" do
      olympic = build(:tournament, type: :olympic)
      round_robin = build(:tournament, type: :round_robin)

      expect(olympic.online_slide_option?(:main_bracket)).to be(true)
      expect(olympic.online_slide_option?(:standings)).to be(false)
      expect(round_robin.online_slide_option?(:standings)).to be(true)
      expect(round_robin.online_slide_option?(:main_bracket)).to be(false)
    end
  end

  describe "editing rules" do
    let(:league) { create(:league) }

    it "is editable unless completed" do
      expect(build(:tournament, league: league)).to be_editable
      expect(build(:tournament, :active, league: league)).to be_editable
      expect(build(:tournament, :completed, league: league)).not_to be_editable
    end

    it "locks type only for an active tournament" do
      expect(build(:tournament, :active, league: league)).to be_type_locked
      expect(build(:tournament, league: league)).not_to be_type_locked
      expect(build(:tournament, :completed, league: league)).not_to be_type_locked
    end

    it "rejects type changes on an active tournament" do
      tournament = create(:tournament, :active, league: league, type: :olympic)

      expect(tournament.update(type: :round_robin)).to be(false)
      expect(tournament.errors[:type]).to include("нельзя изменить у активного турнира")
      expect(tournament.reload.type).to eq("olympic")
    end

    it "does not regenerate match structure for an active tournament" do
      tournament = create(:tournament, :active, league: league, type: :olympic, max_participants: 8)
      match_ids = tournament.matches.pluck(:id)

      tournament.update!(max_participants: 16)

      expect(tournament.matches.pluck(:id)).to match_array(match_ids)
    end
  end

  describe "ranking_method" do
    it "defaults to score_delta" do
      tournament = build(:tournament)
      expect(tournament.ranking_method).to eq("score_delta")
    end

    it "recognizes by_wins" do
      tournament = build(:tournament, ranking_method: :by_wins)
      expect(tournament).to be_by_wins
      expect(tournament).not_to be_score_delta
    end
  end

  describe "#individual_rotation?" do
    it "returns true for americano and mexicano formats" do
      expect(build(:tournament, type: :americano)).to be_individual_rotation
      expect(build(:tournament, type: :mexicano)).to be_individual_rotation
      expect(build(:tournament, type: :olympic)).not_to be_individual_rotation
    end

    it "requires rounds_count for mexicano tournaments" do
      tournament = build(:tournament, type: :mexicano, rounds_count: nil)
      expect(tournament).not_to be_valid
      expect(tournament.errors[:rounds_count]).to be_present
    end
  end

  describe "#loser_bracket_slot_labels" do
    let(:league) { create(:league) }
    let(:tournament) do
      create(:tournament, :registration, league: league, type: :mixed, groups_count: 2, pairs_to_bracket: 1, max_participants: 8)
    end

    it "builds placeholders for non-qualifying mixed group positions" do
      4.times do
        lu1 = create(:league_user, league: league)
        lu2 = create(:league_user, league: league)
        create(:pair, tournament: tournament, player1: lu1, player2: lu2)
      end

      labels = tournament.loser_bracket_slot_labels.values.flat_map(&:values).compact
      expect(labels).to contain_exactly("А2", "Б2")
    end

    it "returns empty labels when there are no loser-bracket slots" do
      tournament.update!(pairs_to_bracket: 2)
      expect(tournament.loser_bracket_slot_labels).to eq({})
    end
  end

  describe "tournaments_quota enforcement" do
    context "when league has quota remaining" do
      let(:league) { create(:league, tournaments_quota: 3) }

      it "allows tournament creation" do
        tournament = build(:tournament, league: league)
        expect(tournament).to be_valid
      end

      it "decrements tournaments_quota by 1 after creation" do
        create(:tournament, league: league)
        expect(league.reload.tournaments_quota).to eq(2)
      end
    end

    context "when league quota is exactly 1" do
      let(:league) { create(:league, tournaments_quota: 1) }

      it "allows creation and decrements quota to 0" do
        create(:tournament, league: league)
        expect(league.reload.tournaments_quota).to eq(0)
      end
    end

    context "when league quota is 0" do
      let(:league) { create(:league, tournaments_quota: 0) }

      it "is invalid" do
        tournament = build(:tournament, league: league)
        expect(tournament).not_to be_valid
        expect(tournament.errors[:base]).to include("квота на создание турниров в этой лиге исчерпана")
      end

      it "does not create a tournament" do
        expect { create(:tournament, league: league) }.to raise_error(ActiveRecord::RecordInvalid)
        expect(league.reload.tournaments_quota).to eq(0)
      end
    end
  end
end
