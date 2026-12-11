import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["decision", "rejection", "reason"]

  open() {
    this.toggle(true)
    this.reasonTarget.focus()
    this.rejectionTarget.scrollIntoView({ block: "nearest" })
  }

  close() {
    this.toggle(false)
  }

  fill({ params: { reason } }) {
    this.reasonTarget.value = reason
    this.reasonTarget.focus()
  }

  toggle(rejecting) {
    this.decisionTarget.hidden = this.decisionTarget.disabled = rejecting
    this.rejectionTarget.hidden = this.rejectionTarget.disabled = !rejecting
  }
}
