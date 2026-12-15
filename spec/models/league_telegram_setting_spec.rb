# == Schema Information
#
# Table name: league_telegram_settings
#
#  id                      :bigint           not null, primary key
#  created_at              :datetime         not null
#  updated_at              :datetime         not null
#  announces_thread_id     :string
#  chat_id                 :string
#  league_id               :bigint           not null
#  match_results_thread_id :string
#
# Indexes
#
#  index_league_telegram_settings_on_chat_id    (chat_id) UNIQUE
#  index_league_telegram_settings_on_league_id  (league_id) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (league_id => leagues.id)
#
require "rails_helper"

RSpec.describe LeagueTelegramSetting, type: :model do
  describe "associations" do
    it "belongs to a league" do
      setting = create(:league_telegram_setting)
      expect(setting.league).to be_a(League)
    end
  end

  describe "validations" do
    it "allows only one setting per league" do
      league = create(:league)
      create(:league_telegram_setting, league: league, chat_id: "-1001")
      duplicate = build(:league_telegram_setting, league: league, chat_id: "-1002")

      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:league_id]).to include("уже имеет настройки Telegram")
    end

    it "rejects a chat id already used by another league" do
      create(:league_telegram_setting, chat_id: "-100999")
      duplicate = build(:league_telegram_setting, chat_id: "  -100999  ")

      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:chat_id]).to include("уже используется другой лигой")
    end

    it "allows blank chat ids on different leagues" do
      create(:league_telegram_setting, chat_id: nil)
      other = build(:league_telegram_setting, chat_id: "  ")

      expect(other).to be_valid
    end
  end
end
