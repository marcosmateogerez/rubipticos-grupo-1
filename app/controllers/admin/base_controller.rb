class Admin::BaseController < ApplicationController
  layout "admin"

  private

  def require_admin_role!
    return unless Current.user&.respond_to?(:role)

    unless Current.user.role == "admin"
      redirect_to admin_root_path, alert: "No tenés permisos para acceder a esta sección."
    end
  end
end