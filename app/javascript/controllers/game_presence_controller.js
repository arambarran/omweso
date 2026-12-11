import { Controller } from "@hotwired/stimulus"

// Keeps a Game page in touch with the server.
// - A seated Player's page checks in every 30 seconds, so the server knows the
//   Player still has the Game open (north_last_seen_at / south_last_seen_at).
// - A page waiting for the other Player reloads itself every 20 seconds, as a
//   fallback in case an Action Cable refresh message was missed.
export default class extends Controller {
  static values = {
    seenUrl: String,
    checkIn: Boolean,
    refresh: Boolean,
    checkInEvery: { type: Number, default: 30000 },
    refreshEvery: { type: Number, default: 20000 }
  }

  connect() {
    if (this.checkInValue) {
      this.checkInTimer = setInterval(() => this.checkIn(), this.checkInEveryValue)
    }
    if (this.refreshValue) {
      this.refreshTimer = setInterval(() => this.reload(), this.refreshEveryValue)
    }
  }

  disconnect() {
    clearInterval(this.checkInTimer)
    clearInterval(this.refreshTimer)
  }

  checkIn() {
    const token = document.querySelector("meta[name='csrf-token']")?.content
    fetch(this.seenUrlValue, {
      method: "POST",
      headers: { "X-CSRF-Token": token },
      credentials: "same-origin"
    }).catch(() => {}) // A missed check-in is retried on the next one.
  }

  reload() {
    Turbo.visit(window.location.href, { action: "replace" })
  }
}
