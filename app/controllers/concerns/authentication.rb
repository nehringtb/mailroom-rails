module Authentication
  extend ActiveSupport::Concern

  included do
    before_action :require_login
    helper_method :current_user, :signed_in?
  end

  class_methods do
    def allow_unauthenticated_access(**options)
      skip_before_action :require_login, **options
    end

    def require_admin(**options)
      before_action :require_admin!, **options
    end
  end

  private

  def current_user
    return @current_user if defined?(@current_user)
    @current_user = session[:user_id] && User.active.find_by(id: session[:user_id])
  end

  def signed_in? = current_user.present?

  def require_login
    return if signed_in?
    session[:return_to] = request.fullpath if request.get?
    redirect_to new_session_path, alert: "Please log in."
  end

  def require_admin!
    redirect_to root_path, alert: "Only administrators can do that." unless current_user&.admin?
  end

  def start_session_for(user)
    return_to = session[:return_to]
    reset_session
    session[:user_id] = user.id
    return_to
  end

  def end_session
    reset_session
  end
end
