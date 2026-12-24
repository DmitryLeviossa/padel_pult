module TournamentCards
  class SendService
    def initialize(bracket)
      @bracket = bracket
    end

    def call
      path = nil
      setting = @bracket.tournament.league.league_telegram_setting
      return false unless setting&.chat_id.present?

      path = ImageService.new(@bracket).call
      TelegramBotService.send_photo(
        chat_id: setting.chat_id,
        thread_id: setting.match_results_thread_id,
        image_path: path,
        caption: caption
      )
      true
    ensure
      FileUtils.rm_f(path) if path
    end

    private

    def caption
      "#{@bracket.tournament.name} · #{@bracket.display_title}"
    end
  end
end
