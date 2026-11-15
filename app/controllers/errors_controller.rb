class ErrorsController < ApplicationController
  allow_unauthenticated_access

  def not_found
    self.status = :not_found
    respond_to do |format|
      format.html { render :not_found, status: :not_found }
      format.json { render json: { error: "Página o recurso no encontrado (404)" }, status: :not_found }
      format.any  { head :not_found }
    end
  end

  def unprocessable
    self.status = :unprocessable_entity
    respond_to do |format|
      format.html { render :unprocessable, status: :unprocessable_entity }
      format.json { render json: { error: "Entidad no procesable (422)" }, status: :unprocessable_entity }
      format.any  { head :unprocessable_entity }
    end
  end

  def internal_server_error
    self.status = :internal_server_error
    respond_to do |format|
      format.html { render :internal_server_error, status: :internal_server_error }
      format.json { render json: { error: "Error interno del servidor (500)" }, status: :internal_server_error }
      format.any  { head :internal_server_error }
    end
  end
end
