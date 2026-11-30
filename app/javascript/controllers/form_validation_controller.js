import { Controller } from "@hotwired/stimulus"

// Reemplaza los mensajes de validación del navegador por mensajes en español
export default class extends Controller {
  connect() {
    this.element.querySelectorAll("input").forEach((input) => {
      input.addEventListener("invalid", () => this.translate(input))
      input.addEventListener("input", () => input.setCustomValidity(""))
    })
  }

  translate(input) {
    input.setCustomValidity("")

    if (input.validity.valueMissing) {
      input.setCustomValidity("Completá este campo.")
    } else if (input.validity.typeMismatch && input.type === "email") {
      input.setCustomValidity("Ingresá un email válido, por ejemplo nombre@ejemplo.com.")
    }
  }
}