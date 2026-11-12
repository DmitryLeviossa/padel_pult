class AddSendMatchResultsToTelegramToTournaments < ActiveRecord::Migration[8.0]
  def change
    add_column :tournaments, :send_match_results_to_telegram, :boolean, null: false, default: true
  end
end
