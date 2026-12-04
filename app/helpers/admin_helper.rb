module AdminHelper
  ROLE_NAMES = { "admin" => "Administrador", "score_editor" => "Editor de puntajes" }.freeze

  # Secciones del panel, si la puede usar un rol que no es admin, darle permiso en Ability.
  def admin_sections
    [
      { key: :players, label: "Jugadores", icon: "bi-people", path: admin_players_path },
      { key: :statistics, label: "Estadísticas", icon: "bi-graph-up-arrow", path: admin_statistics_path },
      { key: :cryptics, label: "Crípticos", icon: "bi-puzzle", path: admin_cryptics_path },
      { key: :scoring, label: "Puntajes", icon: "bi-sliders", path: edit_admin_scoring_path },
      { key: :settings, label: "Configuración", icon: "bi-gear", path: edit_admin_settings_path },
      { key: :sync_runs, label: "Sincronización", icon: "bi-arrow-repeat", path: admin_sync_runs_path },
      { key: :users, label: "Usuarios", icon: "bi-people", path: admin_users_path }
    ]
  end

  # Solo las secciones que el rol del usuario puede usar
  def visible_admin_sections
    admin_sections.select { |section| can?(:access, section[:key]) }
  end

  def role_name(user)
    ROLE_NAMES.fetch(user.role, user.role)
  end

  # Opciones para el select de rol: [["Administrador", "admin"], ...]
  def role_options
    ROLE_NAMES.map { |value, label| [ label, value ] }
  end
end
