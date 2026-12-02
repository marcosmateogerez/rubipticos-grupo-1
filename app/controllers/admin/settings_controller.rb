class Admin::SettingsController < Admin::BaseController
  before_action :set_setting

  def edit
  end

  def update
    if @setting.update(setting_params)
      redirect_to edit_admin_settings_path, notice: t(".success")
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  def set_setting
    @setting = GameSetting.current
  end

  def setting_params
    params.expect(game_setting: [ :source_url, :welcome_text ])
  end
end
