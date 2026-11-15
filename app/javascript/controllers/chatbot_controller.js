import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["container", "content"]

  connect() {
    this.scrollToTop()
  }

  scrollToTop() {
    if (this.hasContainerTarget) {
      this.containerTarget.scrollTop = 0
    }
  }

  navigate(event) {
    // Permite interacción fluida con Turbo Frames
    if (this.hasContainerTarget) {
      this.containerTarget.classList.add("opacity-75")
    }
  }
}
