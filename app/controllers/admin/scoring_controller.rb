class Admin::ScoringController < Admin::BaseController
  def edit
    @updater = ScoringUpdater.new
  end

  def update
    @updater = ScoringUpdater.new(
      points: scoring_params.fetch(:cryptic_type_scores, {}).to_h,
      multipliers: scoring_params.fetch(:difficulty_multipliers, {}).to_h
    )

    if @updater.call
      redirect_to edit_admin_scoring_path, notice: t(".success")
    else
      flash.now[:alert] = t(".failure")
      render :edit, status: :unprocessable_content
    end
  end

  private

  def scoring_params
    params.require(:scoring).permit(cryptic_type_scores: [ :points ], difficulty_multipliers: [ :multiplier ])
  end
end
