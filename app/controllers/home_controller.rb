class HomeController < ApplicationController
  allow_unauthenticated_access

  def index
    @welcome_text = GameSetting.current.welcome_text
  end
end
