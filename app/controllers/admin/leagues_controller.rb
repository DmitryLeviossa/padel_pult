class Admin::LeaguesController < Admin::BaseController

  def index
    @leagues = League.includes(:owner).left_joins(:tournaments).select("leagues.*, COUNT(tournaments.id) AS tournaments_count").group("leagues.id").order(:name)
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

  def league_params
    params.require(:league).permit(:tournaments_quota, :price)
  end
end
