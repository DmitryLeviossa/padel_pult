require "rails_helper"

RSpec.describe Admin::FinanceStatistics do
  include ActiveSupport::Testing::TimeHelpers

  around do |example|
    travel_to(Time.zone.local(2026, 12, 14, 12)) { example.run }
  end

  def create_tournament_at(league, time)
    create(:tournament, league: league).tap do |tournament|
      tournament.update_column(:created_at, time)
    end
  end

  it "sums tournaments created in the period times the league price" do
    owner = create(:user)
    alpha = create(:league, name: "Альфа", owner: owner, price: 1500, tournaments_quota: 10)
    beta = create(:league, name: "Бета", owner: owner, price: 2000, tournaments_quota: 10)
    create(:league, name: "Тихая", owner: owner, price: 1000, tournaments_quota: 5)

    create_tournament_at(alpha, Time.zone.local(2026, 12, 2, 12))
    create_tournament_at(alpha, Time.zone.local(2026, 12, 10, 12))
    create_tournament_at(beta, Time.zone.local(2026, 12, 5, 12))
    create_tournament_at(alpha, Time.zone.local(2026, 11, 20, 12))

    result = described_class.call(period: "current_month")

    expect(result.period).to eq("current_month")
    expect(result.from).to eq(Date.new(2026, 12, 1))
    expect(result.to).to eq(Date.new(2026, 12, 31))
    expect(result.slices.map { |slice| [ slice.league.name, slice.tournaments_count, slice.amount ] }).to eq([
      [ "Альфа", 2, 3000 ],
      [ "Бета", 1, 2000 ]
    ])
    expect(result.total_amount).to eq(5000)
    expect(result.total_count).to eq(3)
  end

  it "limits the previous month and a custom range, and keeps every tournament for all time" do
    league = create(:league, price: 1000, tournaments_quota: 5)
    create_tournament_at(league, Time.zone.local(2026, 11, 30, 23))
    create_tournament_at(league, Time.zone.local(2026, 12, 1, 1))

    previous = described_class.call(period: "previous_month")
    custom = described_class.call(period: "custom", from: "2026-12-01", to: "2026-11-01")
    everything = described_class.call(period: "all")

    expect(previous.slices.first.tournaments_count).to eq(1)
    expect(previous.slices.first.amount).to eq(1000)
    expect(custom.period).to eq("custom")
    expect(custom.from).to eq(Date.new(2026, 11, 1))
    expect(custom.to).to eq(Date.new(2026, 12, 1))
    expect(custom.total_count).to eq(2)
    expect(everything.total_count).to eq(2)
    expect(everything.from).to be_nil
  end

  it "falls back to the current month when the custom range is incomplete" do
    result = described_class.call(period: "custom", from: "2026-12-01", to: "")

    expect(result.period).to eq("current_month")
    expect(result.slices).to eq([])
  end
end
