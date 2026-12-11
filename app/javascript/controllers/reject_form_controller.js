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

  // チップ上のEnterで承認ボタンが押されるのを防ぐ
  ignoreEnter(event) {
    if (event.target.matches("input")) event.preventDefault()
  }

  toggle(rejecting) {
    this.decisionTarget.hidden = this.decisionTarget.disabled = rejecting
    this.rejectionTarget.hidden = this.rejectionTarget.disabled = !rejecting
  }
}
