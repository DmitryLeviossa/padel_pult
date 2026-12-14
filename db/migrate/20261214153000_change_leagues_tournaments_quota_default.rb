class ChangeLeaguesTournamentsQuotaDefault < ActiveRecord::Migration[8.0]
  def change
    change_column_default :leagues, :tournaments_quota, from: 5, to: 0
  end
end
