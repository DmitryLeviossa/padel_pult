module TournamentCards
  class ImageService
    def initialize(bracket)
      @bracket = bracket
      @tournament = bracket.tournament
    end

    def call
      FileUtils.mkdir_p(Rails.root.join("tmp"))
      path = Rails.root.join("tmp", "tournament_card_#{@bracket.id}_#{SecureRandom.hex(4)}.png").to_s
      data = Tournaments::MatchData.new(@tournament)

      if @bracket.group_stage?
        GroupImageService.new(
          tournament: @tournament,
          title: @bracket.display_title,
          group_data: group_data_for(data),
          path: path
        ).call
      else
        rounds, third_place, slot_labels = bracket_payload(data)
        BracketImageService.new(
          tournament: @tournament,
          title: @bracket.display_title,
          rounds: rounds,
          third_place_match: third_place,
          slot_labels: slot_labels,
          path: path
        ).call
      end

      path
    end

    private

    def group_data_for(data)
      if @bracket.manual?
        payload = Array(data.custom_group_data).find { |item| item[:bracket].id == @bracket.id }
        payload&.dig(:group_data) || empty_group_data
      else
        Array(data.group_data).find { |item| item[:group_number] == @bracket.group_number } || empty_group_data
      end
    end

    def bracket_payload(data)
      if @bracket.manual?
        payload = Array(data.custom_bracket_data).find { |item| item[:bracket].id == @bracket.id }
        [ payload&.dig(:rounds) || [], payload&.dig(:third_place), nil ]
      elsif @bracket.loser_bracket?
        [ data.loser_bracket_rounds, data.loser_third_place_match, @tournament.loser_bracket_slot_labels ]
      else
        slot_labels = @tournament.mixed? ? @tournament.bracket_slot_labels : nil
        [ data.bracket_rounds, data.third_place_match, slot_labels ]
      end
    end

    def empty_group_data
      { pairs_ordered: [], stats_by_id: {}, scores: Hash.new { |h, k| h[k] = {} }, match_for: Hash.new { |h, k| h[k] = {} } }
    end
  end
end
