require "rails_helper"

RSpec.describe TournamentCards::GroupImageService do
  let(:pair) { instance_double(Pair, id: 1) }
  let(:opponent) { instance_double(Pair, id: 2) }
  let(:service) do
    described_class.new(
      tournament: instance_double(Tournament, name: "Test Tournament"),
      title: "Группа A",
      group_data: group_data,
      path: "/tmp/unused.png"
    )
  end

  describe "#draw_score_cell" do
    subject(:draw_score_cell) { service.send(:draw_score_cell, canvas, pair, opponent, 0, 1, 0, 0) }

    let(:texts) { [] }
    let(:canvas) { instance_double(TournamentCards::Canvas, rect: nil) }
    let(:score_row) { [ 6, 2 ] }
    let(:group_data) do
      {
        scores: { 1 => { 2 => score_row } },
        match_for: { 1 => { 2 => match } }
      }
    end
    let(:match) { instance_double(Match, pair2_id: 2, match_sets: sets) }

    before do
      allow(canvas).to receive(:text) do |x, y, content, **_opts|
        texts << { x: x, y: y, content: content }
      end
    end

    context "when match has one set" do
      let(:sets) { [ instance_double(MatchSet, pair1_score: 6, pair2_score: 2) ] }

      it "centers score vertically inside the cell" do
        draw_score_cell

        expect(texts).to include(hash_including(y: 34, content: "6:2"))
      end
    end

    context "when match has two sets" do
      let(:sets) do
        [
          instance_double(MatchSet, pair1_score: 6, pair2_score: 2),
          instance_double(MatchSet, pair1_score: 3, pair2_score: 6)
        ]
      end

      it "distributes lines around the cell center" do
        draw_score_cell

        y_positions = texts.map { |item| item[:y] }
        expect(y_positions).to eq([ 26, 42 ])
      end
    end
  end
end
