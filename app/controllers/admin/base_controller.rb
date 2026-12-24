class Admin::BaseController < ApplicationController
  before_action :require_admin!
  before_action :load_tab_counters

  private

  def require_admin!
    redirect_to root_path, alert: "Нет доступа." unless current_user&.id == 1
  end

  def load_tab_counters
    @admin_users_count = User.where(invitation_token: nil).count
    @admin_tournaments_count = Tournament.count
    @admin_bot_requests_count = TelegramBotRequest.count
  end
end
