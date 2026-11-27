class Admin::BaseController < ApplicationController
  layout "admin"

  before_action :require_authentication
  before_action :require_active_user
  before_action :authorize_section!

  private

  # cancancan usa este método para saber quién está logueado
  def current_user
    Current.user
  end

  def require_active_user
    return if Current.user.active?

    terminate_session
    redirect_to new_session_path, alert: "Tu usuario está desactivado."
  end

  # Cada controlador admin pide permiso para su sección: :statistics, :scoring, :users...
  def authorize_section!
    authorize! :access, controller_name.to_sym
  end
end
