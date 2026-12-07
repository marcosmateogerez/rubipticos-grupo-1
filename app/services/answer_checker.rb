class AnswerChecker
  Result = Data.define(:status, :points, :streak, :best_streak, :elapsed_seconds)

  def self.call(game, answer)
    new(game, answer).call
  end

  def initialize(game, answer)
    @game = game
    @answer = answer
  end


  def call
    correct? ? solve! : register_wrong_attempt!
  end

  private

    def correct?
      TextNormalizer.normalize(@answer) == TextNormalizer.normalize(@game.cryptic.answer)
    end

    def solve!
      now = Time.current
      elapsed = (now - @game.started_at).to_i

      Game.transaction do
        @game.update!(solved_at: now, attempts_count: @game.attempts_count + 1)
        streak = StreakCalculator.calcular(@game.player)
        points = ScoreCalculator.calcular(
          @game.cryptic,
          @game.cryptic.difficulty,
          elapsed,
          @game.hints_used,
          streak[:actual],
          daily: @game.daily?
        )
        @game.update!(points: points)

        Result.new(status: :solved, points: points, streak: streak[:actual],
                   best_streak: streak[:mejor], elapsed_seconds: elapsed)
      end
    end

    def register_wrong_attempt!
      @game.attempts_count += 1
      @game.gave_up_at = Time.current if @game.intentos_restantes <= 0
      @game.save!

      status = @game.gave_up_at.present? ? :out_of_attempts : :wrong
      Result.new(status: status, points: 0, streak: nil, best_streak: nil, elapsed_seconds: nil)
    end
end
