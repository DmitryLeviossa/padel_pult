import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["mixedConfig", "olympicConfig", "americanoConfig", "roundRobinConfig", "onlineSlide"]

  connect() {
    this.toggle()
  }

  toggle() {
    const select = this.element.querySelector("select[data-tournament-type-select]")
    const type = select?.value
    const isIndividualRotation = type === "americano" || type === "mexicano"
    this.setVisible(this.mixedConfigTarget, type === "mixed")
    this.setVisible(this.olympicConfigTarget, type === "olympic")
    this.setVisible(this.americanoConfigTarget, isIndividualRotation)
    this.setVisible(this.roundRobinConfigTarget, type === "round_robin")
    this.toggleOnlineSlides(type)
  }

  toggleOnlineSlides(type) {
    this.onlineSlideTargets.forEach((el) => {
      const types = (el.dataset.types || "").split(/\s+/)
      el.classList.toggle("d-none", !types.includes(type))
    })
  }

  setVisible(target, visible) {
    target.classList.toggle("d-none", !visible)
    target.querySelectorAll("input, select, textarea").forEach(el => {
      if (el.tomselect) {
        visible ? el.tomselect.enable() : el.tomselect.disable()
      } else {
        el.disabled = !visible
      }
    })

    // Tom Select measures its control on init. A select inside a hidden block
    // comes out looking like a plain text field, so build it only once visible.
    if (visible && typeof window.initTomSelects === "function") {
      window.initTomSelects(target)
    }
  }
}
