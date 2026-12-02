class Admin::SyncRunsController < Admin::BaseController
  def index
    @sync_runs = SyncRun.includes(:user).order(created_at: :desc).limit(50)
    @source_url = GameSetting.current.source_url
  end

  def show
    @sync_run = SyncRun.find(params[:id])
  end

  def create
    run = CrypticSynchronizer.call(user: Current.user)
    redirect_to admin_sync_run_path(run), **flash_for(run)
  end

  private

    def flash_for(run)
      case run.status
      when "exitosa"      then { notice: "Sincronización completada." }
      when "sin_cambios"  then { notice: "Sin cambios: el catálogo ya estaba actualizado." }
      else                     { alert: "La sincronización falló. Revisá el informe." }
      end
    end
end
