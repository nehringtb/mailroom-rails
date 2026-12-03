class UsersController < ApplicationController
  require_admin
  before_action :set_user, only: %i[edit update]

  def index
    @users = User.ordered
  end

  def new
    @user = User.new
  end

  def create
    @user = User.new(user_params)
    if @user.save
      redirect_to users_path, notice: "Account #{@user.username} created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    attrs = user_params
    attrs = attrs.except(:password, :password_confirmation) if attrs[:password].blank?
    if @user == current_user && (attrs[:active] == "0" || attrs[:admin] == "0")
      @user.assign_attributes(attrs.except(:active, :admin))
      @user.errors.add(:base, "You can't deactivate your own account or remove your own admin access.")
      render :edit, status: :unprocessable_entity
    elsif @user.update(attrs)
      redirect_to users_path, notice: "Account #{@user.username} updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def set_user
    @user = User.find(params[:id])
  end

  def user_params
    params.expect(user: %i[username first_name last_name password password_confirmation admin active])
  end
end
