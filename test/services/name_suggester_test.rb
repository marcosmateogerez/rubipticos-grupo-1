require "test_helper"

class NameSuggesterTest < ActiveSupport::TestCase
  test "Sugiere variante con sufijo _2 cuando el nombre ya está tomado" do
    Player.create!(name: "Pedrito")

    assert_equal "Pedrito_2", NameSuggester.call("Pedrito")
  end

  test "Salta variantes ya ocupadas sin distinguir mayúsculas" do
    Player.create!(name: "Pedrito")
    Player.create!(name: "pedrito_2")
    Player.create!(name: "PEDRITO_3")

    assert_equal "Pedrito_4", NameSuggester.call("Pedrito")
  end

  test "Salta variantes que estén en la lista de nombres bloqueados" do
    Player.create!(name: "Pedrito")
    BlockedName.create!(name: "pedrito_2")

    assert_equal "Pedrito_3", NameSuggester.call("Pedrito")
  end

  test "Trunca nombres largos para respetar el máximo de 20 caracteres" do
    long_name = "JugadorConVeinteLetr"
    Player.create!(name: long_name)

    suggestion = NameSuggester.call(long_name)

    assert_equal "JugadorConVeinteLe_2", suggestion
    assert_operator suggestion.length, :<=, Player::NAME_MAX_LENGTH
  end

  test "Limpia espacios finales al truncar un nombre largo" do
    name_with_space = "Jugador Con Espacios"
    Player.create!(name: name_with_space)

    suggestion = NameSuggester.call(name_with_space)

    assert_equal "Jugador Con Espaci_2", suggestion
    assert_operator suggestion.length, :<=, Player::NAME_MAX_LENGTH
  end

  test "Devuelve nil si el nombre base es muy corto o está bloqueado" do
    assert_nil NameSuggester.call("Ab")

    BlockedName.create!(name: "Ofensivo")
    assert_nil NameSuggester.call("ofensivo")
  end
end
