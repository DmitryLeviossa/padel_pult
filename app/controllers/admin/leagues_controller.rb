class Admin::LeaguesController < ApplicationController
  before_action :require_admin!
  BOT_REQUESTS_PER_PAGE = 100

  def index
    @leagues = League.includes(:owner).left_joins(:tournaments).select("leagues.*, COUNT(tournaments.id) AS tournaments_count").group("leagues.id").order(:name)
    @users = User.where(invitation_token: nil).order(created_at: :desc)
    @clubs = Club.order(:name)
    @tournaments = filtered_tournaments
    @finance = Admin::FinanceStatistics.call(period: params[:period], from: params[:from], to: params[:to])
    @bot_requests_current_page = [params[:bot_page].to_i, 1].max
    @bot_requests_total_count = TelegramBotRequest.count
    @bot_requests_total_pages = [(@bot_requests_total_count.to_f / BOT_REQUESTS_PER_PAGE).ceil, 1].max
    @bot_requests_current_page = [@bot_requests_current_page, @bot_requests_total_pages].min
    @bot_requests = TelegramBotRequest.order(requested_at: :desc, id: :desc)
                                      .limit(BOT_REQUESTS_PER_PAGE)
                                      .offset((@bot_requests_current_page - 1) * BOT_REQUESTS_PER_PAGE)
  end

  def update
    @league = League.find(params[:id])
    if @league.update(league_params)
      head :no_content
    else
      head :unprocessable_entity
    end
  end

  def clear_bot_requests
    TelegramBotRequest.delete_all
    redirect_to admin_leagues_path(tab: "bot"), notice: "Логи бота удалены."
  end

  def destroy_bot_request
    bot_request = TelegramBotRequest.find_by(id: params[:id])

    if bot_request
      bot_request.destroy
      redirect_to admin_leagues_path(tab: "bot", bot_page: params[:bot_page]), notice: "Запись лога удалена."
    else
      redirect_to admin_leagues_path(tab: "bot", bot_page: params[:bot_page]), alert: "Запись лога не найдена."
    end
  end

  private

  def require_admin!
    redirect_to root_path, alert: "Нет доступа." unless current_user&.id == 1
  end

  def league_params
    params.require(:league).permit(:tournaments_quota, :price)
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
