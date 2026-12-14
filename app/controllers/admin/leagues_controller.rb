class Admin::LeaguesController < ApplicationController
  before_action :require_admin!

  def index
    @leagues = League.includes(:owner).left_joins(:tournaments).select("leagues.*, COUNT(tournaments.id) AS tournaments_count").group("leagues.id").order(:name)
    @users = User.where(invitation_token: nil).order(created_at: :desc)
    @clubs = Club.order(:name)
    @finance = Admin::FinanceStatistics.call(period: params[:period], from: params[:from], to: params[:to])
  end

  def update
    @league = League.find(params[:id])
    if @league.update(league_params)
      head :no_content
    else
      head :unprocessable_entity
    end
  end

  private

  def require_admin!
    redirect_to root_path, alert: "Нет доступа." unless current_user&.id == 1
  end

  def league_params
    params.require(:league).permit(:tournaments_quota, :price)
  end
end
