class Admin::ClubsController < Admin::BaseController
  def index
    @clubs = Club.order(:name)
  end

  def create
    @club = Club.new(club_params)
    if @club.save
      redirect_to admin_clubs_path, notice: "Клуб создан."
    else
      redirect_to admin_clubs_path, alert: @club.errors.full_messages.to_sentence
    end
  end

  private

  def club_params
    params.require(:club).permit(:name, :address, :logo)
  end
end
