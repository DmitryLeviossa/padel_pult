class ChangeTournamentStatus3 < ActiveRecord::Migration[8.0]
  def change
    Tournament.find_by(id: 716)&.update(status: :registration)
  end
end
