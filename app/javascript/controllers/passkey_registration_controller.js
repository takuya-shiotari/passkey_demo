import { Controller } from "@hotwired/stimulus"
import { isWebAuthnSupported, registerPasskey } from "lib/webauthn_client"

export default class extends Controller {
  static targets = ["name", "button", "message"]

  connect() {
    if (!isWebAuthnSupported()) {
      this.buttonTarget.disabled = true
      this.showMessage("このブラウザはパスキーに対応していません。", "error")
    }
  }

  async register(event) {
    event.preventDefault()
    this.buttonTarget.disabled = true
    this.showMessage("認証器での本人確認を待っています…")
    try {
      await registerPasskey({ name: this.nameTarget.value })
      window.location.reload()
    } catch (error) {
      this.showMessage(describeError(error), "error")
      this.buttonTarget.disabled = false
    }
  }

  showMessage(text, kind = "info") {
    this.messageTarget.textContent = text
    this.messageTarget.dataset.kind = kind
  }
}

function describeError(error) {
  if (error.name === "InvalidStateError") return "この認証器には登録済みのパスキーがあります。"
  if (error.name === "NotAllowedError") return "キャンセルされたか、時間切れになりました。"
  return error.message
}
