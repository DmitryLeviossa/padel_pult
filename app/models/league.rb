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
class League < ApplicationRecord
  FIRST_LEAGUE_TOURNAMENTS_QUOTA = 5

  belongs_to :owner, class_name: "User"

  has_many :tournaments, dependent: :destroy
  has_many :seasons, dependent: :destroy
  has_many :league_users, dependent: :destroy
  has_many :users, through: :league_users
  has_many :league_invitations
  has_many :telegram_link_codes, dependent: :destroy
  has_one :league_telegram_setting, dependent: :destroy

  has_one_attached :logo
  has_one_attached :online_background

  validates :tournaments_quota, presence: true, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :price, presence: true, numericality: { only_integer: true, greater_than_or_equal_to: 0 }

  before_create :assign_default_tournaments_quota
  after_create :add_owner_as_member

  private

  def assign_default_tournaments_quota
    return if attribute_came_from_user?("tournaments_quota")

    self.tournaments_quota = first_league_for_owner? ? FIRST_LEAGUE_TOURNAMENTS_QUOTA : 0
  end

  def first_league_for_owner?
    owner_id.present? && !self.class.exists?(owner_id: owner_id)
  end

  def add_owner_as_member
    league_users.create!(user: owner)
  end

  def self.ransackable_attributes(auth_object = nil)
    %w[name description created_at]
  end
end
