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

## Gemas utilizadas

Además de las que trae Rails 8 por defecto, sumamos gemas vistas en la Clase 4.

| Gema | Para qué la usamos | Dónde |
|---|---|---|
| `cancancan` | Permisos por rol en el backend (admin / editor de puntajes) | `app/models/ability.rb`, `Admin::BaseController` |
| `rails-i18n` | Traducciones de Rails al español: mensajes de validación, fechas y tiempos | `config/application.rb`, `config/locales/es.yml` |
| `simple_form` | Formularios del panel con estilo Bootstrap y errores de validación automáticos | Vistas de `app/views/admin/` |
| `ransack` | Filtros del listado de crípticos del panel (tipo, dificultad, estado, origen) | `Admin::CrypticsController`, `Cryptic.ransackable_attributes` |
| `kaminari` | Paginación del listado de crípticos del panel | `Admin::CrypticsController`, `app/views/kaminari/` |