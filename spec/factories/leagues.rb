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
FactoryBot.define do
  factory :league do
    sequence(:name) { |n| "League #{n}" }
    association :owner, factory: :user
  end
end
