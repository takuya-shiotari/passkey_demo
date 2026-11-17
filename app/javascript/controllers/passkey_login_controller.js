import { Controller } from "@hotwired/stimulus"
import { isConditionalMediationAvailable, isWebAuthnSupported, loginWithPasskey } from "lib/webauthn_client"

// ログイン画面: 表示時に Conditional UI を待ち受け、ボタンでもログインできる
export default class extends Controller {
  static targets = ["button", "message"]

  async connect() {
    if (!isWebAuthnSupported()) {
      this.buttonTarget.hidden = true
      return
    }
    if (await isConditionalMediationAvailable()) this.startConditional()
  }

  disconnect() {
    this.abortPending()
  }

  async startConditional() {
    this.abortController = new AbortController()
    try {
      await this.signIn({ conditional: true, signal: this.abortController.signal })
    } catch (error) {
      if (error.name !== "AbortError") this.showError(error)
    }
  }

  async loginWithButton(event) {
    event.preventDefault()
    // 待ち受け中の Conditional UI を止めてから、モーダルで要求し直す
    this.abortPending()
    this.buttonTarget.disabled = true
    try {
      await this.signIn({ conditional: false })
    } catch (error) {
      this.showError(error)
      this.buttonTarget.disabled = false
    }
  }

  async signIn(options) {
    const { redirect_to } = await loginWithPasskey(options)
    window.location.assign(redirect_to)
  }

  abortPending() {
    this.abortController?.abort()
    this.abortController = null
  }

  showError(error) {
    this.messageTarget.textContent =
      error.name === "NotAllowedError" ? "キャンセルされたか、時間切れになりました。" : error.message
  }
}
