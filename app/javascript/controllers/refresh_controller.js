import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"

// 開いたままの画面に戻ったとき、通信が戻ったとき、並べ替えが終わったときに、表示を最新にする。
export default class extends Controller {
  receiving = new Set()

  disconnect() {
    this.cancel()
  }

  // Turbo に取得を任せると、通信できないときに今の一覧まで消えてブラウザーのエラー画面になる。
  // そのため先に取得し、取得できたときだけ表示を更新する。
  async refresh(event) {
    if (document.visibilityState !== "visible") return
    // 更新しなかったことを、並べ替え（sortable:finish）に知らせる
    if (this.#operating) return event?.preventDefault()

    // 前に始めた取得の古い内容で、あとから上書きしないようにする
    this.cancel()
    this.request = new AbortController()
    const { signal } = this.request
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

  // 別の端末で削除された品物の編集欄を開こうとしたとき。Turbo は行に「Content missing」と出すので、代わりに表示を最新にする。
  // 500 などのサーバーのエラーは、隠さないように Turbo に任せる
  missing(event) {
    if (event.detail.response.status !== 404) return

    event.preventDefault()
    this.refresh()
  }

  // 読み込み中の編集欄のフレームは、ページの更新（morph）の対象から外す。更新すると src が消え、Turbo が読み込みをやめてしまう
  keepLoading(event) {
    if (event.target.matches("turbo-frame[aria-busy=true]") || this.receiving.has(event.target)) event.preventDefault()
  }

  // Turbo は応答の本文を読み終える前に aria-busy を外すので、読み終えるまで覚えておく
  async receive({ target, detail: { fetchResponse } }) {
    if (!target.matches("turbo-frame")) return

    this.receiving.add(target)
    await fetchResponse.responseHTML.catch(() => {})
    this.receiving.delete(target)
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
