# == Schema Information
#
# Table name: telegram_link_codes
#
#  id         :bigint           not null, primary key
#  code       :string           not null
#  expires_at :datetime         not null
#  purpose    :string           not null
#  used_at    :datetime
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  league_id  :bigint           not null
#
# Indexes
#
#  idx_tg_link_codes_active_lookup         (league_id,purpose,used_at,expires_at)
#  index_telegram_link_codes_on_code       (code) UNIQUE
#  index_telegram_link_codes_on_league_id  (league_id)
#
# Foreign Keys
#
#  fk_rails_...  (league_id => leagues.id)
#
require "rails_helper"

RSpec.describe TelegramLinkCode, type: :model do
  describe ".issue!" do
    it "creates active code for league and purpose" do
      league = create(:league)

      code = described_class.issue!(league: league, purpose: TelegramLinkCode::PURPOSE_CHAT)

      expect(code).to be_persisted
      expect(code.league).to eq(league)
      expect(code.purpose).to eq(TelegramLinkCode::PURPOSE_CHAT)
      expect(code.code).to match(/\A[A-Z0-9]{8}\z/)
      expect(code.expires_at).to be > Time.current
    end
  end

  describe ".find_active" do
    it "finds only unexpired and unused code for matching purpose" do
      code = create(:telegram_link_code, code: "abc12345", purpose: TelegramLinkCode::PURPOSE_CHAT, expires_at: 5.minutes.from_now)
      create(:telegram_link_code, code: "abc12346", purpose: TelegramLinkCode::PURPOSE_CHAT, expires_at: 1.minute.ago)
      create(:telegram_link_code, code: "abc12347", purpose: TelegramLinkCode::PURPOSE_CHAT, used_at: Time.current, expires_at: 5.minutes.from_now)

      found = described_class.find_active(code: "  AbC12345 ", purpose: TelegramLinkCode::PURPOSE_CHAT)

      expect(found).to eq(code)
    end

    it "does not return code with different purpose" do
      create(:telegram_link_code, code: "abc12345", purpose: TelegramLinkCode::PURPOSE_MATCH_RESULTS_THREAD, expires_at: 5.minutes.from_now)

      found = described_class.find_active(code: "abc12345", purpose: TelegramLinkCode::PURPOSE_CHAT)

      expect(found).to be_nil
    end
  end
end
