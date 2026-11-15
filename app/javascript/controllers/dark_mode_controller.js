import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["icon", "label"]

  connect() {
    this.storageKey = "rubipticos-theme"
    const savedTheme = localStorage.getItem(this.storageKey)
    const systemPrefersDark = window.matchMedia("(prefers-color-scheme: dark)").matches
    const theme = savedTheme || (systemPrefersDark ? "dark" : "light")
    this.applyTheme(theme)
  }

  toggle() {
    const currentTheme = document.documentElement.getAttribute("data-bs-theme") || "light"
    const newTheme = currentTheme === "dark" ? "light" : "dark"
    this.applyTheme(newTheme)
    localStorage.setItem(this.storageKey, newTheme)
  }

  applyTheme(theme) {
    document.documentElement.setAttribute("data-bs-theme", theme)

    if (this.hasIconTarget) {
      if (theme === "dark") {
        this.iconTarget.className = "bi bi-sun-fill text-warning"
      } else {
        this.iconTarget.className = "bi bi-moon-stars-fill text-secondary"
      }
    }

    if (this.hasLabelTarget) {
      this.labelTarget.textContent = theme === "dark" ? "Modo Claro" : "Modo Oscuro"
    }
  }
}
