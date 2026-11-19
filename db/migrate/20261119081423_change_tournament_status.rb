class ChangeTournamentStatus < ActiveRecord::Migration[8.0]
  def change
    Tournament.find_by(id: 701)&.update(status: :registration)
  end
end
