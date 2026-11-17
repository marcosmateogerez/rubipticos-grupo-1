import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["input", "counter", "status"]
  static values = {
    min: { type: Number, default: 3 },
    max: { type: Number, default: 20 }
  }

  connect() {
    this.updateCounter()
  }

  updateCounter() {
    if (!this.hasInputTarget || !this.hasCounterTarget) return

    const length = this.inputTarget.value.length
    this.counterTarget.textContent = `${length} / ${this.maxValue} caracteres`

    if (length > this.maxValue) {
      this.counterTarget.classList.remove("text-body-secondary")
      this.counterTarget.classList.add("text-danger", "fw-semibold")
    } else {
      this.counterTarget.classList.remove("text-danger", "fw-semibold")
      this.counterTarget.classList.add("text-body-secondary")
    }
  }

  apply(event) {
    const suggestedName = event.params.name
    if (!suggestedName || !this.hasInputTarget) return

    this.inputTarget.value = suggestedName
    this.inputTarget.classList.remove("is-invalid")
    this.inputTarget.setAttribute("aria-invalid", "false")
    this.updateCounter()

    if (this.hasStatusTarget) {
      this.statusTarget.textContent = `Sugerencia aplicada: ${suggestedName}.`
    }

    this.inputTarget.focus()
  }
}
