import { Controller } from "@hotwired/stimulus"

// Polls the notification feed for the PWA badge and optional browser
// notifications. Turbo Streams keep the badge live when Action Cable is up;
// polling covers reconnects, background tabs and Service Worker notifications.
export default class extends Controller {
  static values = {
    feedUrl: String,
    interval: { type: Number, default: 45000 },
    messages: { type: Object, default: {} }
  }

  static targets = ["permissionButton"]

  connect() {
    this.lastSeenId = null
    this.polling = false
    this.updatePermissionButton()
    this.refresh()
    this.timer = window.setInterval(() => this.refresh(), this.intervalValue)
    this.handleVisibility = () => {
      if (!document.hidden) this.refresh()
    }
    document.addEventListener("visibilitychange", this.handleVisibility)
  }

  disconnect() {
    window.clearInterval(this.timer)
    document.removeEventListener("visibilitychange", this.handleVisibility)
  }

  async refresh() {
    if (this.polling || !this.feedUrlValue) return
    if (typeof navigator !== "undefined" && !navigator.onLine) return

    this.polling = true
    try {
      const response = await fetch(this.feedUrlValue, {
        headers: { Accept: "application/json" },
        credentials: "same-origin"
      })
      if (!response.ok) return

      const data = await response.json()
      this.updateBadges(data.unread_count || 0)
      this.checkForNewNotifications(data.notifications || [])
    } catch (error) {
      // Offline or session expired; next poll will retry.
    } finally {
      this.polling = false
    }
  }

  updateBadges(count) {
    this.element.querySelectorAll("[data-notifications-badge]").forEach((badge) => {
      badge.textContent = count > 99 ? "99+" : String(count)
      badge.hidden = count <= 0
    })
  }

  checkForNewNotifications(notifications) {
    if (!notifications.length) {
      if (this.lastSeenId === null) this.lastSeenId = 0
      return
    }

    const newestId = Math.max(...notifications.map((notification) => notification.id))

    if (this.lastSeenId === null) {
      this.lastSeenId = newestId
      return
    }

    const fresh = notifications
      .filter((notification) => notification.id > this.lastSeenId)
      .sort((a, b) => b.id - a.id)

    this.lastSeenId = Math.max(this.lastSeenId, newestId)
    if (fresh.length === 0) return

    fresh.slice(0, 3).forEach((notification) => this.showBrowserNotification(notification))
  }

  async showBrowserNotification(notification) {
    if (!("Notification" in window) || Notification.permission !== "granted") return

    const options = {
      body: notification.body || "",
      icon: "/icons/icon-192.png",
      badge: "/icons/badge-96.png",
      tag: `opencondo-${notification.id}`,
      data: { url: notification.link || "/notifications" }
    }

    try {
      if ("serviceWorker" in navigator) {
        const registration = await navigator.serviceWorker.ready
        if (registration && registration.showNotification) {
          await registration.showNotification(notification.title, options)
          return
        }
      }
      const fallback = new Notification(notification.title, options)
      fallback.onclick = () => {
        window.focus()
        window.location.href = notification.link || "/notifications"
      }
    } catch (error) {
      // Notification display is best-effort.
    }
  }

  async enableBrowserNotifications() {
    if (!("Notification" in window)) {
      this.setButtonLabel((this.messagesValue || {}).unavailable || "Notifications unavailable")
      return
    }

    const permission = await Notification.requestPermission()
    this.updatePermissionButton()
    if (permission === "granted") {
      this.refresh()
    }
  }

  updatePermissionButton() {
    if (!this.hasPermissionButtonTarget) return
    const button = this.permissionButtonTarget
    const label = button.querySelector("[data-notifications-label]") || button
    const icon = button.querySelector("[data-notifications-icon]")

    const messages = this.messagesValue || {}

    if (!("Notification" in window)) {
      label.textContent = messages.unavailable || "Notifications unavailable"
      button.disabled = true
      return
    }

    if (Notification.permission === "granted") {
      label.textContent = messages.enabled || "Browser notifications on"
      if (icon) icon.hidden = false
      button.dataset.state = "granted"
    } else if (Notification.permission === "denied") {
      label.textContent = messages.blocked || "Notifications blocked in browser"
      button.dataset.state = "denied"
    } else {
      label.textContent = messages.enable || "Enable browser notifications"
      button.dataset.state = "default"
    }
  }

  setButtonLabel(text) {
    if (!this.hasPermissionButtonTarget) return
    const label = this.permissionButtonTarget.querySelector("[data-notifications-label]") || this.permissionButtonTarget
    label.textContent = text
  }
}
