import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  connect() {
    this.timer = setInterval(() => Turbo.visit(window.location.href, { action: "replace" }), 20000)
  }

  disconnect() {
    clearInterval(this.timer)
  }
}