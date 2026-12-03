require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "downcases and strips email_address" do
    user = User.new(email_address: " DOWNCASED@EXAMPLE.COM ")
    assert_equal("downcased@example.com", user.email_address)
  end

  test "no acepta un email con formato inválido" do
    user = User.new(email_address: "sin-arroba", password: "clave1234")
    assert_not user.valid?
    assert user.errors.of_kind?(:email_address, :invalid)
  end

  test "exige una contraseña de al menos 8 caracteres" do
    user = User.new(email_address: "nuevo@example.com", password: "corta")
    assert_not user.valid?
    assert user.errors.of_kind?(:password, :too_short)
  end

  test "al editar, una contraseña vacía conserva la anterior" do
    user = users(:editor)
    assert user.update(password: "", password_confirmation: "")
    assert user.reload.authenticate("password")
  end

  test "el último admin activo no puede dejar de ser admin" do
    admin = users(:admin)
    assert_not admin.update(role: "score_editor")
    assert_includes admin.errors[:base], "Tiene que quedar al menos un administrador activo."
  end

  test "el último admin activo no puede desactivarse" do
    assert_not users(:admin).update(active: false)
  end

  test "si hay otro admin activo, uno de los dos sí puede desactivarse" do
    users(:inactive).update!(active: true)
    assert users(:admin).update(active: false)
  end
end
