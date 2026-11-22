module ErrorHandling
  extend ActiveSupport::Concern

  included do
    # Rails busca los rescue_from de abajo hacia arriba:
    # el genérico va primero para que los específicos tengan prioridad.
    unless Rails.application.config.consider_all_requests_local
      rescue_from StandardError, with: :handle_internal_server_error
    end

    rescue_from ActiveRecord::RecordNotFound, with: :handle_not_found
    rescue_from ActionController::ParameterMissing, with: :handle_bad_request
    rescue_from CanCan::AccessDenied, with: :handle_forbidden
  end

  private

  def handle_not_found(exception)
    Rails.logger.warn("[ErrorHandling] 404 No Encontrado: #{exception.message}")
    respond_to do |format|
      format.html { render "errors/not_found", status: :not_found, layout: error_layout }
      format.json { render json: { error: "Recurso no encontrado" }, status: :not_found }
      format.any  { head :not_found }
    end
  end

  def handle_forbidden(exception)
    Rails.logger.warn("[ErrorHandling] 403 Prohibido: #{exception.message}")
    respond_to do |format|
      format.html { render "errors/forbidden", status: :forbidden, layout: error_layout }
      format.json { render json: { error: "No tenés permisos para acceder a este recurso." }, status: :forbidden }
      format.any  { head :forbidden }
    end
  end

  def handle_bad_request(exception)
    Rails.logger.warn("[ErrorHandling] 400 Solicitud Inválida: #{exception.message}")
    respond_to do |format|
      format.html do
        redirect_back fallback_location: root_path, alert: "Solicitud inválida: faltan parámetros requeridos."
      end
      format.json { render json: { error: exception.message }, status: :bad_request }
      format.any  { head :bad_request }
    end
  end

  def handle_internal_server_error(exception)
    Rails.logger.error("[ErrorHandling] 500 Error Interno: #{exception.class} - #{exception.message}\n#{exception.backtrace&.first(10)&.join("\n")}")
    respond_to do |format|
      format.html { render "errors/internal_server_error", status: :internal_server_error, layout: error_layout }
      format.json { render json: { error: "Ha ocurrido un error inesperado en el servidor." }, status: :internal_server_error }
      format.any  { head :internal_server_error }
    end
  end

  def error_layout
    self.class.name.start_with?("Admin::") ? "admin" : "application"
  end
end
