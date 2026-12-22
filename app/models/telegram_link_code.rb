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
class TelegramLinkCode < ApplicationRecord
  PURPOSE_CHAT = "chat".freeze
  PURPOSE_MATCH_RESULTS_THREAD = "match_results_thread".freeze
  PURPOSES = [PURPOSE_CHAT, PURPOSE_MATCH_RESULTS_THREAD].freeze

  belongs_to :league

  validates :purpose, inclusion: { in: PURPOSES }
  validates :code, presence: true, uniqueness: true
  validates :expires_at, presence: true

  before_validation :normalize_code

  scope :active, -> { where(used_at: nil).where("expires_at > ?", Time.current) }

  def self.issue!(league:, purpose:, expires_in: 10.minutes)
    create!(
      league: league,
      purpose: purpose,
      code: generate_unique_code,
      expires_at: Time.current + expires_in
    )
  end

  def self.find_active(code:, purpose:)
    active.find_by(code: code.to_s.strip.upcase, purpose: purpose)
  end

  private_class_method def self.generate_unique_code
    loop do
      code = SecureRandom.alphanumeric(8).upcase
      return code unless exists?(code: code)
    end
  end

  private

  def normalize_code
    self.code = code.to_s.strip.upcase
  end
end
