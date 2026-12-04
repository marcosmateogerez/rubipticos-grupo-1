class Admin::ScoringController < Admin::BaseController
  def edit
    @updater = ScoringUpdater.new
  end

  def update
    values = scoring_params.to_h
    @updater = ScoringUpdater.new(
      points: values.fetch(:cryptic_type_scores, {}),
      multipliers: values.fetch(:difficulty_multipliers, {})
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
