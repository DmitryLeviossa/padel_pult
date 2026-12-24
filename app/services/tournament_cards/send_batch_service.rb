module TournamentCards
  class SendBatchService
    def initialize(tournament)
      @tournament = tournament
    end

    def call
      setting = @tournament.league.reload.league_telegram_setting
      return false unless setting&.chat_id.present?

      brackets = ordered_brackets
      return false if brackets.empty?

      image_paths = brackets.map { |bracket| ImageService.new(bracket).call }
      TelegramBotService.send_media_group(
        chat_id: setting.chat_id,
        thread_id: setting.match_results_thread_id,
        image_paths: image_paths,
        caption: caption
      )
      true
    ensure
      Array(image_paths).each { |path| FileUtils.rm_f(path) if path.present? }
    end

    private

    def ordered_brackets
      @tournament.brackets
                 .order(Arel.sql("CASE bracket_type WHEN 'group' THEN 0 WHEN 'bracket' THEN 1 WHEN 'loser_bracket' THEN 2 ELSE 3 END"))
                 .order(:group_number, :id)
                 .to_a
    end

    def caption
      "#{@tournament.name} · группы и сетки"
    end
  end
end
