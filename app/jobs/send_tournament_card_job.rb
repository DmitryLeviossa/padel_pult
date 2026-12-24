class SendTournamentCardJob < ApplicationJob
  queue_as :default

  def perform(bracket_id)
    bracket = Bracket.includes(tournament: { league: :league_telegram_setting }).find(bracket_id)
    TournamentCards::SendService.new(bracket).call
  rescue StandardError => e
    Rails.logger.error("SendTournamentCardJob failed for bracket #{bracket_id}: #{e.class}: #{e.message}")
    raise
  end
end
