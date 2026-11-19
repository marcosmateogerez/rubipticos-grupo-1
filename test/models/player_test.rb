require "test_helper"

class PlayerTest < ActiveSupport::TestCase
  test "Crea un jugador válido con token generado automáticamente y alias nombre" do
    player = Player.create!(name: "Pedrito")

    assert player.persisted?
    assert_predicate player.token, :present?
    assert_equal "Pedrito", player.nombre
    assert_not player.blocked?
  end

  test "Valida que el nombre tenga entre 3 y 20 caracteres" do
    too_short = Player.new(name: "Ab")
    assert_not too_short.valid?
    assert_includes too_short.errors[:name], "Debe tener al menos 3 caracteres"

    min_valid = Player.new(name: "Sol")
    assert min_valid.valid?

    max_valid = Player.new(name: "A" * 20)
    assert max_valid.valid?

    too_long = Player.new(name: "A" * 21)
    assert_not too_long.valid?
    assert_includes too_long.errors[:name], "No puede tener más de 20 caracteres"
  end

  test "Rechaza nombres con espacios al principio o al final" do
    leading = Player.new(name: " Pedrito")
    assert_not leading.valid?
    assert_includes leading.errors[:name], "No puede tener espacios al principio ni al final"

    trailing = Player.new(name: "Pedrito ")
    assert_not trailing.valid?
    assert_includes trailing.errors[:name], "No puede tener espacios al principio ni al final"
  end

  test "Valida unicidad del nombre sin distinguir mayúsculas" do
    Player.create!(name: "Pedrito")

    duplicate = Player.new(name: "pedrito")
    assert_not duplicate.valid?
    assert duplicate.name_taken?
  end

  test "Rechaza nombres incluidos en la lista de nombres bloqueados" do
    BlockedName.create!(name: "Ofensivo")

    player = Player.new(name: "ofensivo")
    assert_not player.valid?
    assert_includes player.errors[:name], "No está disponible porque fue bloqueado por un administrador"
  end

  test "block! y unblock! actualizan el estado del jugador y la tabla blocked_names" do
    player = Player.create!(name: "MalNombre")

    player.block!
    assert player.reload.blocked?
    assert BlockedName.blocked?("malnombre")

    player.unblock!
    assert_not player.reload.blocked?
    assert_not BlockedName.blocked?("malnombre")
  end
end
