class Admin::TournamentsController < Admin::BaseController
  def index
    @tournament_statuses = [["Черновик", "draft"], ["Регистрация", "registration"], ["Активный", "active"], ["Завершён", "completed"], ["Отменён", "cancelled"]]
    @tournaments_filtered = params[:tournament_id].present? || params[:league_id].present? || params[:tournament_status].present?
    @leagues = League.order(:name)
    @tournaments = filtered_tournaments
  end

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

  def tournament_params
    params.require(:tournament).permit(:status)
  end

  def filtered_tournaments
    scope = Tournament.includes(:league).order(id: :desc)
    scope = scope.where(id: params[:tournament_id]) if params[:tournament_id].present?
    scope = scope.where(league_id: params[:league_id]) if params[:league_id].present?
    if params[:tournament_status].present?
      scope = Tournament.statuses.key?(params[:tournament_status]) ? scope.where(status: params[:tournament_status]) : scope.none
    end
    scope
  end
end
