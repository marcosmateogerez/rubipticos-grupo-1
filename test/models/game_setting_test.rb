require "test_helper"

class GameSettingTest < ActiveSupport::TestCase
 test "current devuelve la única configuración" do
    assert_equal game_settings(:default), GameSetting.current
  end

  test "rechaza una URL que no empieza con http o https" do
    setting = GameSetting.current
    setting.source_url = "ftp://ejemplo.com"
    assert_not setting.valid?
  end

  test "la base no permite una segunda fila de configuración" do
    assert_raises(ActiveRecord::StatementInvalid) do
      GameSetting.insert!({ id: 2, source_url: "https://otra.com", welcome_text: "" })
    end
  end
    test "rechaza un texto de bienvenida vacío" do
    setting = GameSetting.current
    setting.welcome_text = ""
    assert_not setting.valid?
  end
end
