// 資料 12枚目: 登録もログインも「options を取る → 認証器に頼む → 結果を送る」の同じ形

// CSRF トークンを付けて JSON を POST する fetch
export async function postJSON(url, body = {}) {
  const token = document.querySelector('meta[name="csrf-token"]')?.content
  const response = await fetch(url, {
    method: "POST",
    headers: { "Content-Type": "application/json", "Accept": "application/json", "X-CSRF-Token": token },
    body: JSON.stringify(body),
    credentials: "same-origin"
  })
  const json = await response.json().catch(() => ({}))
  if (!response.ok) throw new Error(json.error || `通信に失敗しました（${response.status}）`)
  return json
}

export function isWebAuthnSupported() {
  return typeof window.PublicKeyCredential?.parseCreationOptionsFromJSON === "function"
}

export async function isConditionalMediationAvailable() {
  return isWebAuthnSupported() &&
    (await window.PublicKeyCredential.isConditionalMediationAvailable?.()) === true
}

// 資料 6枚目 ①〜⑤ / 10枚目と対
export async function registerPasskey({ name }) {
  const json = await postJSON("/passkeys/create_options")
  const options = PublicKeyCredential.parseCreationOptionsFromJSON(json)
  const credential = await navigator.credentials.create({ publicKey: options })
  return postJSON("/passkeys", { credential: credential.toJSON(), name })
}

// 資料 7枚目 ①〜⑤ / 11枚目と対
// conditional: true なら入力欄のオートフィル候補にパスキーを出す（Conditional UI）
export async function loginWithPasskey({ conditional = false, signal } = {}) {
  const json = await postJSON("/passkey_session/get_options")
  const options = PublicKeyCredential.parseRequestOptionsFromJSON(json)
  const credential = await navigator.credentials.get({
    publicKey: options,
    signal,
    ...(conditional ? { mediation: "conditional" } : {})
  })
  return postJSON("/passkey_session", { credential: credential.toJSON() })
}
