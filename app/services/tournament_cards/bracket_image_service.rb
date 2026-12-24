module TournamentCards
  class BracketImageService
    PAD = 28
    HEADER_H = 96
    ROUND_HEADER_H = 28
    MATCH_W = 250
    MATCH_H = 70
    COL_GAP = 40
    FIRST_GAP = 18
    THIRD_GAP = 40

    def initialize(tournament:, title:, rounds:, third_place_match:, path:, slot_labels: nil)
      @tournament = tournament
      @title = title
      @rounds = Array(rounds).map { |matches| Array(matches).sort_by(&:position) }
      @third_place_match = third_place_match
      @slot_labels = slot_labels || {}
      @path = path
    end

    def call
      layout = build_layout
      canvas = Canvas.new(layout[:width], layout[:height])
      draw_header(canvas, layout[:width])
      draw_connectors(canvas, layout)
      draw_rounds(canvas, layout)
      draw_third_place(canvas, layout)
      canvas.text(PAD, layout[:height] - 16, "ПАДЕЛ Пульт", fill: "#6c7a99", size: 13)
      canvas.save(@path)
    end

    private

    def build_layout
      first_count = [ @rounds.first&.size.to_i, 1 ].max
      first_slot = MATCH_H + FIRST_GAP
      rounds_top = HEADER_H + ROUND_HEADER_H
      positions = []

      @rounds.each_with_index do |matches, round_idx|
        positions[round_idx] = matches.each_with_index.map do |match, idx|
          x = PAD + round_idx * (MATCH_W + COL_GAP)
          y = if round_idx.zero?
            rounds_top + idx * first_slot
          else
            child_a = positions[round_idx - 1][idx * 2]
            child_b = positions[round_idx - 1][idx * 2 + 1]
            if child_a && child_b
              ((child_a[:y] + child_b[:y]) / 2.0)
            elsif child_a
              child_a[:y]
            else
              rounds_top + idx * first_slot * (2 ** round_idx)
            end
          end
          { match: match, x: x, y: y }
        end
      end

      bracket_bottom = if positions.first&.any?
        positions.first.last[:y] + MATCH_H
      else
        rounds_top + MATCH_H
      end

      third_y = nil
      if @third_place_match
        third_y = bracket_bottom + THIRD_GAP + 24
        bracket_bottom = third_y + MATCH_H
      end

      width = PAD * 2 + [ @rounds.size, 1 ].max * MATCH_W + [ @rounds.size - 1, 0 ].max * COL_GAP
      height = bracket_bottom + PAD + 28
      { width: width, height: height, positions: positions, third_y: third_y, rounds_top: rounds_top }
    end

    def draw_header(canvas, width)
      canvas.text(PAD, 38, Canvas.truncate(@tournament.name, width - PAD * 2, 16), fill: "#9fb0d0", size: 16)
      canvas.text(PAD, 72, @title, fill: "#ffffff", size: 28, bold: true)
    end

    def draw_rounds(canvas, layout)
      layout[:positions].each_with_index do |round_positions, round_idx|
        next if round_positions.empty?

        label = round_positions.first[:match].elimination_stage_label || "Раунд #{round_idx + 1}"
        header_x = round_positions.first[:x] + MATCH_W / 2
        canvas.text(header_x, HEADER_H + 18, label, fill: "#9fb0d0", size: 13, bold: true, anchor: :middle)
        round_positions.each { |slot| draw_match(canvas, slot[:match], slot[:x], slot[:y]) }
      end
    end

    def draw_connectors(canvas, layout)
      layout[:positions].each_with_index do |round_positions, round_idx|
        next if round_idx.zero?

        round_positions.each_with_index do |slot, idx|
          child_a = layout[:positions][round_idx - 1][idx * 2]
          child_b = layout[:positions][round_idx - 1][idx * 2 + 1]
          next unless child_a

          parent_left = slot[:x]
          parent_cy = slot[:y] + MATCH_H / 2.0
          mid_x = child_a[:x] + MATCH_W + COL_GAP / 2.0

          [ child_a, child_b ].compact.each do |child|
            child_cy = child[:y] + MATCH_H / 2.0
            canvas.line(child[:x] + MATCH_W, child_cy, mid_x, child_cy, stroke: "#3d4d73")
          end

          if child_b
            canvas.line(mid_x, child_a[:y] + MATCH_H / 2.0, mid_x, child_b[:y] + MATCH_H / 2.0, stroke: "#3d4d73")
          end
          canvas.line(mid_x, parent_cy, parent_left, parent_cy, stroke: "#3d4d73")
        end
      end
    end

    def draw_third_place(canvas, layout)
      return unless @third_place_match && layout[:third_y]

      x = PAD
      y = layout[:third_y]
      canvas.text(x + MATCH_W / 2, y - 10, "Матч за 3-е место", fill: "#9fb0d0", size: 13, bold: true, anchor: :middle)
      draw_match(canvas, @third_place_match, x, y)
    end

    def draw_match(canvas, match, x, y)
      canvas.round_rect(x, y, MATCH_W, MATCH_H, fill: "#151d33", radius: 8, stroke: "#2a3550")
      canvas.line(x, y + MATCH_H / 2.0, x + MATCH_W, y + MATCH_H / 2.0, stroke: "#2a3550", stroke_width: 1)
      draw_team(canvas, match, match.pair1, match.pair1_id, 0, x, y)
      draw_team(canvas, match, match.pair2, match.pair2_id, 1, x, y + MATCH_H / 2.0)
    end

    def draw_team(canvas, match, pair, pair_id, slot_idx, x, y)
      winner = match.winner_id.present? && match.winner_id == pair_id
      loser = match.winner_id.present? && pair_id.present? && match.winner_id != pair_id

      name = team_name(match, pair, slot_idx)
      color = if pair.nil?
        "#6c7a99"
      elsif winner
        "#69db7c"
      elsif loser
        "#8b97b3"
      else
        "#ffffff"
      end
      canvas.text(x + 12, y + 23, Canvas.truncate(name, MATCH_W - 70, 13), fill: color, size: 13, bold: winner)

      scores = team_scores(match, slot_idx)
      scores.each_with_index do |score, idx|
        canvas.text(x + MATCH_W - 12 - (scores.size - 1 - idx) * 22, y + 23, score.to_s, fill: color, size: 13, bold: true, anchor: :end)
      end
    end

    def team_name(match, pair, slot_idx)
      return match.pair_display_name(pair) if pair
      return "Свободен" if match.bye?

      slot_key = slot_idx.zero? ? :pair1 : :pair2
      @slot_labels.dig(match.position, slot_key).presence || "…"
    end

    def team_scores(match, slot_idx)
      sets = match.match_sets.sort_by(&:set_number)
      if sets.any?
        sets.map { |set| slot_idx.zero? ? set.pair1_score : set.pair2_score }
      elsif slot_idx.zero? && match.pair1_score.present?
        [ match.pair1_score ]
      elsif slot_idx == 1 && match.pair2_score.present?
        [ match.pair2_score ]
      else
        []
      end
    end
  end
end
