class SendTournamentCardsJob < ApplicationJob
  queue_as :default

  def perform(tournament_id)
    tournament = Tournament.includes(league: :league_telegram_setting).find(tournament_id)
    TournamentCards::SendBatchService.new(tournament).call
  rescue StandardError => e
    Rails.logger.error("SendTournamentCardsJob failed for tournament #{tournament_id}: #{e.class}: #{e.message}")
    raise
  end
end
