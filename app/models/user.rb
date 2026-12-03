class User < ApplicationRecord
  PASSWORD_MIN_LENGTH = 8

  has_secure_password
  has_many :sessions, dependent: :destroy

  enum :role, { admin: "admin", score_editor: "score_editor" }, validate: true

  scope :active_admins, -> { where(role: "admin", active: true) }

  normalizes :email_address, with: ->(e) { e.strip.downcase }
  validates :email_address, presence: true, uniqueness: true,
                            format: { with: URI::MailTo::EMAIL_REGEXP, allow_blank: true }
  validates :password, length: { minimum: PASSWORD_MIN_LENGTH }, allow_nil: true
  validate :keeps_an_active_admin, on: :update

  private

  # Si este usuario era el ultimo admin activo, no puede dejar de ser admin ni desactivarse
  def keeps_an_active_admin
    was_active_admin = role_was == "admin" && active_was
    return unless was_active_admin && !(admin? && active?)
    return if User.active_admins.where.not(id: id).exists?

    errors.add(:base, "Tiene que quedar al menos un administrador activo.")
  end
end
