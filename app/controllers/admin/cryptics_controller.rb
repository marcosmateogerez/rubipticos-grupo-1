class Admin::CrypticsController < Admin::BaseController
  before_action :set_cryptic, only: %i[activate deactivate]

  def index
    @q = Cryptic.ransack(params[:q])
    @cryptics = @q.result.order(:source_id).page(params[:page]).per(20)
    @stats = CrypticStatsQuery.call(@cryptics.map(&:id))
  end

  def activate
    @cryptic.activate!
    redirect_back_or_to admin_cryptics_path, notice: t(".success"), status: :see_other
  end

  def deactivate
    @cryptic.deactivate!
    redirect_back_or_to admin_cryptics_path, notice: t(".success"), status: :see_other
  end

  private

  def set_cryptic
    @cryptic = Cryptic.find(params[:id])
  end
end
