class Admin::UsersController < Admin::BaseController
  def index
    @users = User.where(invitation_token: nil).order(created_at: :desc)
  end
end
