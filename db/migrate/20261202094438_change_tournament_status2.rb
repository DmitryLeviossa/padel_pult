class ChangeTournamentStatus2 < ActiveRecord::Migration[8.0]
  def change
    Tournament.find_by(id: 715)&.update(status: :registration)
  end
end
