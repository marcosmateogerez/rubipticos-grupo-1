class LeaderboardsController < ApplicationController
  allow_unauthenticated_access

  def index
    @leaderboard = LeaderboardQuery.new(
      tab: params[:tab],
      difficulty: params[:difficulty],
      current_player: current_player
    )
    @entries = @leaderboard.top_entries
    @current_player_entry = @leaderboard.current_player_entry
  end
end
