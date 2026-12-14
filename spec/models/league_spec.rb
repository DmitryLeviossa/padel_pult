# == Schema Information
#
# Table name: leagues
#
#  id                :bigint           not null, primary key
#  description       :text
#  name              :string           not null
#  price             :integer          default(1000), not null
#  tournaments_quota :integer          default(0), not null
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#  owner_id          :bigint           not null
#
# Indexes
#
#  index_leagues_on_owner_id  (owner_id)
#
# Foreign Keys
#
#  fk_rails_...  (owner_id => users.id)
#
require "rails_helper"

RSpec.describe League, type: :model do
  describe "price" do
    it "defaults to 1000" do
      expect(create(:league).price).to eq(1000)
    end
  end

  describe "callbacks" do
    it "adds the owner as a league member on create" do
      league = create(:league)
      expect(league.users).to include(league.owner)
    end
  end

  describe "tournaments_quota on create" do
    let(:owner) { create(:user) }

    it "gives 5 tournaments to the owner's first league" do
      league = create(:league, owner: owner)

      expect(league.tournaments_quota).to eq(5)
    end

    it "gives 0 tournaments when the owner already has a league" do
      create(:league, owner: owner)

      second_league = create(:league, owner: owner)

      expect(second_league.tournaments_quota).to eq(0)
    end

    it "does not count leagues the user only belongs to" do
      other_league = create(:league)
      create(:league_user, league: other_league, user: owner)

      league = create(:league, owner: owner)

      expect(league.tournaments_quota).to eq(5)
    end

    it "keeps an explicitly assigned quota" do
      create(:league, owner: owner)

      second_league = create(:league, owner: owner, tournaments_quota: 3)

      expect(second_league.tournaments_quota).to eq(3)
    end
  end
end
