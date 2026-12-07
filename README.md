# 💎 Rubípticos - Grupo 1

Aplicación web desarrollada en Ruby on Rails para jugar a crípticos en español.

---

## 👥 Integrantes

* **Ian Kieferling** — Legajo: `25647/2`
* **Luciano De Marco** — Legajo: `21194/5`
* **Salvador Ferrea** — Legajo: `14986/0`
* **Marcos Gerez** — Legajo: `21248/1`
* **Camila Landucci** — Legajo: `18784/8`

---

## 🛠️ Requisitos técnicos

* **Ruby:** 3.3 o superior
* **Ruby on Rails:** 8.1+
* **Base de datos:** SQLite3
* **Git**

---

## 🚀 Instalación y ejecución local

1. **Clonar el repositorio:**
   ```bash
   git clone https://github.com/marcosmateogerez/rubipticos-grupo-1.git
   cd rubipticos-grupo-1
   ```

2. **Instalar dependencias:**
   ```bash
   bundle install
   ```

3. **Preparar la base de datos y cargar los datos iniciales:**

   * **En sistemas \*nix (Linux / macOS / WSL):**
     ```bash
     bin/rails db:setup
     ```
   * **En Windows (PowerShell / CMD):**
     ```powershell
     ruby bin/rails db:setup
     ```

   > **Requiere conexión a internet:** `db:setup` carga el catálogo de crípticos desde la API de la cátedra (`https://ecorrons.github.io/cryptics-api`). Sin conexión, el resto de los datos se carga igual y el error queda informado; los crípticos se pueden sincronizar después desde **Admin → Sincronización**.

4. **Levantar el servidor de desarrollo:**

   * **En sistemas \*nix (Linux / macOS / WSL):**
     ```bash
     bin/rails server
     ```
   * **En Windows (PowerShell / CMD):**
     ```powershell
     ruby bin/rails server
     ```

5. **Ejecutar la suite de tests (opcional):**

   * **En sistemas \*nix (Linux / macOS / WSL):**
     ```bash
     bin/rails test
     ```
   * **En Windows (PowerShell / CMD):**
     ```powershell
     ruby bin/rails test
     ```

6. **Acceder desde el navegador:**
   * **Sitio público:** `http://localhost:3000`
   * **Panel de administración:** `http://localhost:3000/admin`

## Usuarios de prueba

Se crean con `bin/rails db:setup` (o `bin/rails db:seed`).

| Rol | Email | Contraseña |
|---|---|---|
| Administrador | `admin@rubipticos.test` | `admin1234` |
| Editor de puntajes | `editor@rubipticos.test` | `editor1234` |

Para crear un administrador real (por ejemplo, el primero en producción):

  bin/rails admin:create EMAIL=admin@ejemplo.com PASSWORD=una-clave-segura

Si falta algún dato o el email ya existe, la tarea no crea nada y muestra el error.

## Decisiones de diseño

### Reinicio de la tabla de posiciones
Reiniciar la tabla no borra partidas. Guardamos la fecha del reinicio en `leaderboard_reset_at` (en `game_settings`) y el ranking solo cuenta las partidas jugadas después. Si borráramos las partidas, un jugador podría volver a jugar crípticos que ya jugó y se perderían las rachas y las estadísticas.

### Desactivar en vez de borrar
Los crípticos y los usuarios del backend no se borran, se desactivan con el campo `active`. Un críptico puede tener partidas jugadas y un usuario puede tener sincronizaciones registradas, así que borrarlos dejaría registros apuntando a algo que no existe.

### Permisos con cancancan
Las reglas de qué puede hacer cada rol están juntas en `app/models/ability.rb`. Todos los controladores del panel heredan de `Admin::BaseController`, que pide sesión iniciada y chequea los permisos antes de cada acción. Si un editor de puntajes entra a otra página escribiendo la URL, recibe nuestra página de error 403.

### Siempre queda un admin activo
No se puede desactivar ni sacarle el rol al último admin activo. Esta regla está como validación en el modelo `User` y no en la base de datos, porque depende de las otras filas de la tabla (cuántos admins activos quedan) y un check constraint solo mira la fila que se guarda.

### Sincronización como servicio
La sincronización del catálogo está en un objeto de servicio y no en el controlador, para mantener el controlador simple. El botón "Sincronizar ahora" y `db/seeds.rb` usan el mismo servicio, así la carga inicial pasa por las mismas validaciones y queda registrada igual que una sincronización normal.

### Estadísticas de crípticos en una sola consulta
`CrypticStatsQuery` calcula las veces jugado, el porcentaje resuelto y el tiempo promedio de los crípticos de la página con una sola consulta agrupada. Así evitamos hacer una consulta por cada críptico del listado.

### Los puntos se guardan al resolver
Cada partida guarda sus puntos en `games.points` cuando se resuelve. Si el admin cambia los puntos por tipo o los multiplicadores, las partidas viejas no se recalculan y la tabla de posiciones no cambia.

### El cronómetro arranca con el botón Jugar
Al elegir la dificultad se asigna el críptico, pero la partida queda con `started_at` vacío. Recién cuando el jugador toca "Jugar" se guarda la hora de inicio y se muestra el enunciado. El tiempo siempre se calcula en el servidor.

### El jugador se identifica con una cookie firmada
El jugador no tiene cuenta. Al elegir un nombre se le asigna un token y se guarda en una cookie firmada (`cookies.signed`), así no se puede falsificar. La cookie guarda solo el token: los puntos, las partidas y la racha están en la base de datos. "Empezar como otro jugador" borra la cookie, pero el jugador anterior sigue en la base y en el ranking.

### Normalización de respuestas
Las respuestas y las validaciones de los crípticos usan el mismo módulo `TextNormalizer`: pasa a mayúsculas, saca tildes, espacios y signos, y conserva la Ñ para distinguirla de la N.

### Errores propios
El concern `ErrorHandling` atrapa con `rescue_from` los errores esperables (registro inexistente, parámetros faltantes, acceso denegado) y muestra páginas en castellano. Las URLs que no existen van a `ErrorsController` a través de `config.exceptions_app`.

## Gemas utilizadas

Además de las que trae Rails 8 por defecto, sumamos gemas vistas en la Clase 4.

| Gema | Para qué la usamos | Dónde |
|---|---|---|
| `cancancan` | Permisos por rol en el backend (admin / editor de puntajes) | `app/models/ability.rb`, `Admin::BaseController` |
| `rails-i18n` | Traducciones de Rails al español: mensajes de validación, fechas y tiempos | `config/application.rb`, `config/locales/es.yml` |
| `simple_form` | Formularios del panel con estilo Bootstrap y errores de validación automáticos | Vistas de `app/views/admin/` |
| `ransack` | Filtros del listado de crípticos del panel (tipo, dificultad, estado, origen) | `Admin::CrypticsController`, `Cryptic.ransackable_attributes` |
| `kaminari` | Paginación del listado de crípticos del panel | `Admin::CrypticsController`, `app/views/kaminari/` |