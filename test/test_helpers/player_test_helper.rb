module PlayerTestHelper
  def play_as(player)
    ActionDispatch::TestRequest.create.cookie_jar.tap do |cookie_jar|
      cookie_jar.signed[:player_token] = player.token
      cookies["player_token"] = cookie_jar[:player_token]
    end
  end

  def forget_player
    cookies.delete("player_token")
  end
end

ActiveSupport.on_load(:action_dispatch_integration_test) do
  include PlayerTestHelper
end
