# frozen_string_literal: true

class Ability
  include CanCan::Ability

  def initialize(user)
    return unless user&.active?

    if user.admin?
      can :manage, :all
    elsif user.score_editor?
      can :access, :dashboard
      can :access, :scoring
    end
  end
end
