require "test_helper"

class WordplayValidatorTest < ActiveSupport::TestCase
  # Arma un críptico con lo mínimo; cada test pisa lo que necesita.
  # Solo miramos los errores de :material, que son los que agrega el WordplayValidator.
  def build_cryptic(**attrs)
    Cryptic.new({ source_id: "t-1", difficulty: "facil", definitions: [], indicators: [] }.merge(attrs))
  end

  def wordplay_errors(cryptic)
    cryptic.valid?
    cryptic.errors[:material]
  end

  test "Oculta: acepta si la respuesta está escrita dentro del material" do
    c = build_cryptic(kind: "oculta", statement: "Pato rosado esconde un animal de las corridas",
                      enumeration: "(4)", answer: "TORO", material: [ "Pato rosado" ])
    assert_empty wordplay_errors(c)
  end

  test "Oculta: rechaza si la respuesta no está dentro del material" do
    c = build_cryptic(kind: "oculta", statement: "Pato blanco esconde un animal de las corridas",
                      enumeration: "(4)", answer: "TORO", material: [ "Pato blanco" ])
    assert_includes wordplay_errors(c), "no contiene la respuesta oculta"
  end

  test "Anagrama: acepta si el material tiene exactamente las mismas letras" do
    c = build_cryptic(kind: "anagrama", statement: "Amor loco da una fruta del bosque",
                      enumeration: "(4)", answer: "MORA", material: [ "Amor" ])
    assert_empty wordplay_errors(c)
  end

  test "Anagrama: rechaza si sobra o falta alguna letra" do
    c = build_cryptic(kind: "anagrama", statement: "Amor loco da una fruta del bosque",
                      enumeration: "(4)", answer: "MURA", material: [ "Amor" ])
    assert_includes wordplay_errors(c), "no tiene las mismas letras que la respuesta"
  end

  test "Anagrama: ignora tildes y mayúsculas" do
    c = build_cryptic(kind: "anagrama", statement: "Monja alborotada da un fiambre",
                      enumeration: "(5)", answer: "JAMÓN", material: [ "Monja" ])
    assert_empty wordplay_errors(c)
  end

  test "Iniciales: acepta si las primeras letras forman la respuesta" do
    c = build_cryptic(kind: "iniciales", statement: "Al principio, ocho sapos observan un animal peludo",
                      enumeration: "(3)", answer: "OSO", material: [ "ocho sapos observan" ])
    assert_empty wordplay_errors(c)
  end

  test "Iniciales: ignora signos pegados a las palabras" do
    c = build_cryptic(kind: "iniciales", statement: "Al principio, ¡ocho sapos observan un animal peludo",
                      enumeration: "(3)", answer: "OSO", material: [ "¡ocho sapos observan" ])
    assert_empty wordplay_errors(c)
  end

  test "Iniciales: rechaza si las primeras letras no forman la respuesta" do
    c = build_cryptic(kind: "iniciales", statement: "Al principio, ocho ranas observan un animal peludo",
                      enumeration: "(3)", answer: "OSO", material: [ "ocho ranas observan" ])
    assert_includes wordplay_errors(c), "las iniciales no forman la respuesta"
  end

  test "Finales: acepta si las últimas letras forman la respuesta, salteando conectores" do
    c = build_cryptic(kind: "finales", statement: "Colas de álbum, casa y amor dan agua salada",
                      enumeration: "(3)", answer: "MAR", material: [ "álbum, casa y amor" ])
    assert_empty wordplay_errors(c)
  end

  test "Finales: rechaza si las últimas letras no forman la respuesta" do
    c = build_cryptic(kind: "finales", statement: "Colas de pasos mono papa dan el astro rey",
                      enumeration: "(3)", answer: "SOL", material: [ "pasos mono papa" ])
    assert_includes wordplay_errors(c), "las letras finales no forman la respuesta"
  end

  test "No valida el juego de palabras de los otros tipos" do
    c = build_cryptic(kind: "charada", statement: "Tour con el astro rey da una flor",
                      enumeration: "(7)", answer: "GIRASOL", material: [ "Tour", "el astro rey" ])
    assert_empty wordplay_errors(c)
  end
end
