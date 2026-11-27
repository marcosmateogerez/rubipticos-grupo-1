class Admin::StatisticsController < Admin::BaseController
  def index
    @stats = GameStatistics.new(days: params[:days])
    @data_available      = @stats.data_available?
    @overview            = @stats.overview
    @most_played_kinds   = @stats.most_played_kinds
    @player_solve_rates  = @stats.player_solve_rates(limit: 10)
    @difficulty_breakdown = @stats.difficulty_breakdown
    @daily_activity      = @stats.daily_activity
    @hints_distribution  = @stats.hints_distribution
  end
end
