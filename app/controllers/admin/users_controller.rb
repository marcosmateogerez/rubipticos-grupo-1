class Admin::UsersController < Admin::BaseController
  before_action :set_user, only: %i[edit update]

  def index
    @users = User.order(:email_address)
  end

  def new
    @user = User.new(role: "score_editor")
  end

  def create
    @user = User.new(user_params)
    if @user.save
      redirect_to admin_users_path, notice: t(".success")
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    if @user.update(user_params)
      redirect_to admin_users_path, notice: t(".success"), status: :see_other
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  def set_user
    @user = User.find(params[:id])
  end

  # Nadie puede cambiar su propio rol ni desactivarse a sí mismo
  def user_params
    fields = [ :email_address, :password, :password_confirmation ]
    fields += [ :role, :active ] unless @user == Current.user
    params.expect(user: fields)
  end
end
