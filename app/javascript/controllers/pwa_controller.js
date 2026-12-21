import { Controller } from "@hotwired/stimulus"

// Progressive Web App controller:
// - registers the service worker and surfaces update prompts
// - handles online/offline status banners
// - captures beforeinstallprompt and offers a custom install button
// - provides iOS "Add to Home Screen" guidance
export default class extends Controller {
  static targets = ["install", "iosHint", "offlineBanner", "offlineChip", "updateToast"]

  connect() {
    this.deferredPrompt = null
    this.reloading = false
    this.registration = null
    this.isStandalone =
      window.matchMedia("(display-mode: standalone)").matches ||
      window.navigator.standalone === true

    this.handleOnline = this.updateConnectivity.bind(this)
    this.handleOffline = this.updateConnectivity.bind(this)
    this.handleInstallPrompt = this.captureInstallPrompt.bind(this)
    this.handleAppInstalled = this.handleInstalled.bind(this)

    window.addEventListener("online", this.handleOnline)
    window.addEventListener("offline", this.handleOffline)
    window.addEventListener("beforeinstallprompt", this.handleInstallPrompt)
    window.addEventListener("appinstalled", this.handleAppInstalled)

    this.updateConnectivity()
    this.updateInstallVisibility()
    this.registerServiceWorker()
  }

  disconnect() {
    window.removeEventListener("online", this.handleOnline)
    window.removeEventListener("offline", this.handleOffline)
    window.removeEventListener("beforeinstallprompt", this.handleInstallPrompt)
    window.removeEventListener("appinstalled", this.handleAppInstalled)
  }

  registerServiceWorker() {
    if (!("serviceWorker" in navigator)) return

    const register = () => {
      navigator.serviceWorker
        .register("/service-worker.js?v=4", { scope: "/" })
        .then((registration) => {
          this.registration = registration

          if (registration.waiting) this.showUpdateToast()

          registration.addEventListener("updatefound", () => {
            const installing = registration.installing
            if (!installing) return
            installing.addEventListener("statechange", () => {
              if (installing.state === "installed" && navigator.serviceWorker.controller) {
                this.showUpdateToast()
              }
            })
          })

          navigator.serviceWorker.addEventListener("controllerchange", () => {
            if (this.reloading) window.location.reload()
          })
        })
        .catch(() => {})
    }

    if (document.readyState === "complete") {
      register()
    } else {
      window.addEventListener("load", register, { once: true })
    }
  }

  updateConnectivity() {
    const online = navigator.onLine

    this.offlineBannerTargets.forEach((el) => {
      el.hidden = online
    })

    this.offlineChipTargets.forEach((el) => {
      el.hidden = online
    })

    this.element.classList.toggle("is-offline", !online)
  }

  captureInstallPrompt(event) {
    event.preventDefault()
    this.deferredPrompt = event
    this.updateInstallVisibility()
  }

  handleInstalled() {
    this.deferredPrompt = null
    this.updateInstallVisibility()
  }

  updateInstallVisibility() {
    const canPrompt = this.deferredPrompt !== null
    const canGuideIos = this.isIos() && !this.isStandalone

    this.installTargets.forEach((el) => {
      el.hidden = this.isStandalone || (!canPrompt && !canGuideIos)
    })
  }

  install() {
    if (this.deferredPrompt) {
      const promptEvent = this.deferredPrompt
      this.deferredPrompt = null
      promptEvent.prompt()
      promptEvent.userChoice.then(() => this.updateInstallVisibility()).catch(() => {})
      return
    }

    if (this.isIos()) {
      this.iosHintTargets.forEach((el) => {
        el.hidden = false
      })
    }
  }

  dismissIosHint() {
    this.iosHintTargets.forEach((el) => {
      el.hidden = true
    })
  }

  showUpdateToast() {
    this.updateToastTargets.forEach((el) => {
      el.hidden = false
    })
  }

  dismissUpdate() {
    this.updateToastTargets.forEach((el) => {
      el.hidden = true
    })
  }

  applyUpdate() {
    if (!this.registration || !this.registration.waiting) {
      window.location.reload()
      return
    }

    this.reloading = true
    this.registration.waiting.postMessage({ type: "SKIP_WAITING" })
    window.setTimeout(() => window.location.reload(), 1200)
  }

  isIos() {
    const userAgent = window.navigator.userAgent || ""
    const isIPadOs = userAgent.includes("Macintosh") && navigator.maxTouchPoints > 1
    return /iPad|iPhone|iPod/.test(userAgent) || isIPadOs
  }
}
