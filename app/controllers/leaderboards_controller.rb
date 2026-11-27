class LeaderboardsController < ApplicationController
  allow_unauthenticated_access

  def index
    @leaderboard = LeaderboardQuery.new(
      tab: params[:tab],
      difficulty: params[:difficulty]
    )
    @entries = @leaderboard.top_entries
  end
end
