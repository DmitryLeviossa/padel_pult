class Admin::ClubsController < ApplicationController
  before_action :require_admin!

  def create
    @club = Club.new(club_params)
    if @club.save
      redirect_to admin_leagues_path(tab: "clubs"), notice: "Клуб создан."
    else
      redirect_to admin_leagues_path(tab: "clubs"), alert: @club.errors.full_messages.to_sentence
    end
  end

  private

  def require_admin!
    redirect_to root_path, alert: "Нет доступа." unless current_user&.id == 1
  end

  def club_params
    params.require(:club).permit(:name, :address, :logo)
  end
end
