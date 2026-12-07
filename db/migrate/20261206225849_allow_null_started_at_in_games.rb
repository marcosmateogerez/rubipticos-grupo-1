class AllowNullStartedAtInGames < ActiveRecord::Migration[8.1]
  def change
    change_column_null :games, :started_at, true
  end
end
