require "test_helper"

class BlockedNameTest < ActiveSupport::TestCase
  test "Es válido con un nombre presente y único" do
    blocked = BlockedName.new(name: "Insulto")
    assert blocked.valid?
  end

  test "Normaliza espacios en los extremos al asignar el nombre" do
    blocked = BlockedName.create!(name: "  Ofensivo  ")
    assert_equal "Ofensivo", blocked.name
  end

  test "No permite nombres vacíos ni duplicados sin distinguir mayúsculas" do
    BlockedName.create!(name: "Prohibido")

    empty = BlockedName.new(name: "   ")
    assert_not empty.valid?

    duplicate = BlockedName.new(name: "prohibido")
    assert_not duplicate.valid?
  end

  test "blocked? detecta nombres bloqueados sin distinguir mayúsculas" do
    BlockedName.create!(name: "Trolleo")

    assert BlockedName.blocked?("trolleo")
    assert BlockedName.blocked?("  TROLLEO ")
    assert_not BlockedName.blocked?("Pedrito")
    assert_not BlockedName.blocked?("")
  end
end
