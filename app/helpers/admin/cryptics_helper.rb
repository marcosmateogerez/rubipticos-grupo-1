module Admin::CrypticsHelper
  # Opciones para un select de filtro: [["Fácil", "facil"], ...], con el texto traducido
  def enum_filter_options(enum_values, scope)
    enum_values.keys.map { |value| [ t("#{scope}.#{value}"), value ] }
  end

  # 95 → "1m 35s"; sin partidas resueltas → "—"
  def solve_time(seconds)
    return "—" if seconds.nil?

    "#{seconds / 60}m #{seconds % 60}s"
  end
end
