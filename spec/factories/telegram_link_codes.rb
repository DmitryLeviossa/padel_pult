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
FactoryBot.define do
  factory :telegram_link_code do
    association :league
    purpose { TelegramLinkCode::PURPOSE_CHAT }
    sequence(:code) { |n| "CODE#{n.to_s.rjust(4, '0')}" }
    expires_at { 10.minutes.from_now }
    used_at { nil }
  end
end
