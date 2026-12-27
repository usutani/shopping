import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"

// 開いたままの画面に戻ったときや、通信が戻ったときに、表示を最新にする。
// Turbo に取得を任せると、通信できないときに今の一覧まで消えてブラウザーのエラー画面になる。
// そのため先に取得し、取得できたときだけ表示を更新する。
export default class extends Controller {
  disconnect() {
    this.cancel()
  }

  async refresh() {
    if (document.visibilityState !== "visible" || this.#operating) return

    this.cancel()
    const { signal } = this.request = new AbortController()
    const url = window.location.href

    try {
      const response = await fetch(url, { headers: { "Accept": "text/html" }, cache: "no-store", signal })
      if (!response.ok) return

      const responseHTML = await response.text()
      if (signal.aborted) return

      Turbo.visit(url, { action: "replace", response: { statusCode: response.status, responseHTML, redirected: false } })
    } catch {
      // 通信できないときは、今の表示のままにする
    }
  }

  // 操作や画面の移動が始まったら、その前に取得した古い内容で上書きしないようにやめる
  cancel() {
    this.request?.abort()
    this.request = null
  }

  // 送信中、画面の移動中、編集欄の読み込み中、ドラッグ中
  get #operating() {
    return document.querySelector("form[aria-busy=true], html[aria-busy=true], turbo-frame[aria-busy=true], .item-list--dragging") !== null
  }
}
