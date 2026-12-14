class Admin::TournamentsController < ApplicationController
  before_action :require_admin!

  def update
    tournament = Tournament.find(params[:id])
    status = tournament_params[:status].to_s
    unless Tournament.statuses.key?(status)
      head :unprocessable_entity
      return
    end

    tournament.update_columns(status: status, updated_at: Time.current)
    head :no_content
  end

  private

  def require_admin!
    redirect_to root_path, alert: "Нет доступа." unless current_user&.id == 1
  end

  def tournament_params
    params.require(:tournament).permit(:status)
  end
end
