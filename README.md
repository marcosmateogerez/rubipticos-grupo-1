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

## Gemas utilizadas

Además de las que trae Rails 8 por defecto, sumamos gemas vistas en la Clase 4.

 Gema | Para qué la usamos | Dónde |

- `cancancan`: utilizada para permisos por rol en el backend (admin / editor de puntajes) | `app/models/ability.rb`, `Admin::BaseController` |

