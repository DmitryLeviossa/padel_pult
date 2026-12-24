require "rails_helper"

RSpec.describe SendTournamentCardJob, type: :job do
  let(:bracket) { create(:bracket) }

  it "sends the generated card" do
    expect(TournamentCards::SendService).to receive(:new).with(bracket).and_return(instance_double(TournamentCards::SendService, call: true))

    described_class.new.perform(bracket.id)
  end
end
