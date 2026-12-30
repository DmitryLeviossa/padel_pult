module TournamentCards
  class GroupImageService
    PAD = 28
    HEADER_H = 96
    COL_NUM = 44
    COL_PAIR = 230
    COL_SCORE = 72
    COL_WINS = 48
    COL_DIFF = 78
    COL_PLACE = 64
    ROW_H = 68
    HEAD_H = 40

    def initialize(tournament:, title:, group_data:, path:)
      @tournament = tournament
      @title = title
      @group_data = group_data
      @path = path
    end

    def call
      pairs = Array(@group_data[:pairs_ordered])
      cols = pairs.size
      table_w = COL_NUM + COL_PAIR + (cols * COL_SCORE) + COL_WINS + COL_DIFF + COL_PLACE
      width = PAD * 2 + table_w
      height = HEADER_H + HEAD_H + (pairs.size * ROW_H) + PAD + 28

      canvas = Canvas.new(width, height)
      draw_header(canvas, width)
      draw_table(canvas, pairs, table_w)
      canvas.text(PAD, height - 16, "ПАДЕЛ Пульт", fill: "#6c7a99", size: 13)
      canvas.save(@path)
    end

    private

    def draw_header(canvas, width)
      canvas.text(PAD, 38, Canvas.truncate(@tournament.name, width - PAD * 2, 16), fill: "#9fb0d0", size: 16)
      canvas.text(PAD, 72, @title, fill: "#ffffff", size: 28, bold: true)
    end

    def draw_table(canvas, pairs, table_w)
      x0 = PAD
      y0 = HEADER_H
      canvas.round_rect(x0, y0, table_w, HEAD_H + pairs.size * ROW_H, fill: "#121a30", radius: 12, stroke: "#2a3550")

      draw_header_row(canvas, pairs, x0, y0)
      pairs.each_with_index do |pair, row_idx|
        draw_row(canvas, pairs, pair, row_idx, x0, y0 + HEAD_H + row_idx * ROW_H)
      end
    end

    def draw_header_row(canvas, pairs, x0, y0)
      canvas.rect(x0, y0, table_width(pairs), HEAD_H, fill: "#1a2440")
      headers = [ "№", "Пара" ] + pairs.each_index.map { |i| "#{i + 1})" } + [ "В", "Разница", "Место" ]
      cursor = x0
      column_widths(pairs.size).each_with_index do |width, idx|
        label = headers[idx]
        if idx == 1
          canvas.text(cursor + 10, y0 + 26, label, fill: "#c5d0e6", size: 13, bold: true)
        else
          canvas.text(cursor + width / 2, y0 + 26, label, fill: "#c5d0e6", size: 13, bold: true, anchor: :middle)
        end
        cursor += width
      end
    end

    def draw_row(canvas, pairs, pair, row_idx, x0, y)
      bg = pair.seeded? ? "#2a2618" : (row_idx.even? ? "#121a30" : "#16203a")
      canvas.rect(x0, y, table_width(pairs), ROW_H, fill: bg)

      stat = @group_data[:stats_by_id][pair.id] || {}
      values_x = x0
      canvas.text(values_x + COL_NUM / 2, y + 36, (row_idx + 1).to_s, fill: "#ffffff", size: 14, anchor: :middle)
      values_x += COL_NUM

      pair_name = "#{pair.player1.short_name} / #{pair.player2.short_name}"
      canvas.text(values_x + 10, y + 36, Canvas.truncate(pair_name, COL_PAIR - 16, 14), fill: "#ffffff", size: 14)
      values_x += COL_PAIR

      pairs.each_with_index do |opp, col_idx|
        draw_score_cell(canvas, pair, opp, row_idx, col_idx, values_x, y)
        values_x += COL_SCORE
      end

      canvas.text(values_x + COL_WINS / 2, y + 36, stat[:wins].to_i.to_s, fill: "#ffffff", size: 14, bold: true, anchor: :middle)
      values_x += COL_WINS

      diff = stat[:games_diff].to_i
      diff_label = diff.positive? ? "+#{diff}" : diff.to_s
      canvas.text(values_x + COL_DIFF / 2, y + 36, diff_label, fill: "#ffffff", size: 14, anchor: :middle)
      values_x += COL_DIFF

      canvas.text(values_x + COL_PLACE / 2, y + 36, stat[:place].to_s, fill: "#ffffff", size: 15, bold: true, anchor: :middle)
    end

    def draw_score_cell(canvas, pair, opp, row_idx, col_idx, x, y)
      if row_idx == col_idx
        canvas.rect(x + 4, y + 8, COL_SCORE - 8, ROW_H - 16, fill: "#0c1326")
        return
      end

      score = @group_data[:scores].dig(pair.id, opp.id)
      unless score
        canvas.text(x + COL_SCORE / 2, y + 36, "—", fill: "#6c7a99", size: 14, anchor: :middle)
        return
      end

      win = score[0] > score[1]
      color = win ? "#69db7c" : "#ff8787"
      match = @group_data[:match_for].dig(pair.id, opp.id)
      sets = match&.match_sets || []
      cell_is_pair2 = match && match.pair2_id == pair.id

      if sets.any?
        labels = sets.map do |set|
          cell_is_pair2 ? "#{set.pair2_score}:#{set.pair1_score}" : "#{set.pair1_score}:#{set.pair2_score}"
        end
        line_height = 16
        center_y = y + (ROW_H / 2.0)

        labels.each_with_index do |label, idx|
          offset = (idx - ((labels.size - 1) / 2.0)) * line_height
          text_y = (center_y + offset).round
          canvas.text(x + COL_SCORE / 2, text_y, label, fill: color, size: 13, bold: true, anchor: :middle)
        end
      else
        canvas.text(x + COL_SCORE / 2, y + 36, "#{score[0]}/#{score[1]}", fill: color, size: 13, bold: true, anchor: :middle)
      end
    end

    def column_widths(pair_count)
      [ COL_NUM, COL_PAIR ] + Array.new(pair_count, COL_SCORE) + [ COL_WINS, COL_DIFF, COL_PLACE ]
    end

    def table_width(pairs)
      column_widths(pairs.size).sum
    end
  end
end
