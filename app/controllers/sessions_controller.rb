class SessionsController < ApplicationController
  allow_unauthenticated_access only: %i[new create]
  rate_limit to: 10, within: 3.minutes, only: :create, with: -> { redirect_to new_session_path, alert: "Too many attempts. Try again later." }

  def new
    redirect_to root_path if signed_in?
  end

  def create
    user = User.active.find_by(username: params[:username].to_s.strip.downcase)
    if user&.authenticate(params[:password].to_s)
      redirect_to start_session_for(user) || root_path
    else
      flash.now[:alert] = "Login error: wrong username or password."
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    end_session
    redirect_to new_session_path, notice: "Logged out."
  end
end
