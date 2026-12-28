import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"

// 並べ替えを保存してから、そのあとに取得した一覧を表示するまで true。
// 保存を待つ間に画面を移っても残るように、コントローラーの外に置く
export let outdated = false

// 表示を最新にする。更新できなかったときは false を返す。
// Turbo に取得を任せると、通信できないときに今の一覧まで消えてブラウザーのエラー画面になる。
// そのため先に取得し、取得できたときだけ表示を更新する。
async function updatePage(request) {
  const { signal } = request
  const url = window.location.href

  try {
    const response = await fetch(url, { headers: { "Accept": "text/html" }, cache: "no-store", signal })
    if (!response.ok) return false

    const responseHTML = await response.text()
    if (signal.aborted) return false

    Turbo.visit(url, { action: "replace", response: { statusCode: response.status, responseHTML, redirected: false } })
    return true
  } catch {
    // 通信できないときは、今の表示のままにする
    return false
  }
}

// 開いたままの画面に戻ったとき、通信が戻ったとき、並べ替えのあとに、表示を最新にする。
export default class extends Controller {
  receiving = new Set()

  disconnect() {
    this.cancel()
  }

  async refresh() {
    if (document.visibilityState !== "visible" || this.#operating) return

    // 前に始めた取得の古い内容で、あとから上書きしないようにする
    this.cancel()
    const request = this.request = new AbortController()
    if (await updatePage(request)) this.showing = true
    if (this.request === request) this.request = null
  }

  // 並べ替えの保存が終わったとき
  outdate() {
    outdated = true
    // 保存を待つ間に画面を移っていたら、「戻る」で保存前の一覧が出ないようにする
    Turbo.cache.clear()
    this.cancel()
    this.retry()
  }

  // 画面が表示されたとき。保存より前に作られたページかもしれないので、自分で取得した一覧だけを最新とみなす
  loaded() {
    if (this.showing && this.#sortable) outdated = false
    this.showing = false
    this.retry()
  }

  // ほかの操作を優先して更新をやめていたら、もう一度更新する
  retry() {
    if (outdated && this.#sortable && !this.request) this.refresh()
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
    this.showing = false
  }

  // 並べ替えのできる一覧（準備の画面）が表示されているか
  get #sortable() {
    return document.querySelector("[data-controller=sortable]") !== null
  }

  // 送信中、画面の移動中、編集欄の読み込み中、ドラッグ中
  get #operating() {
    // Turbo は、取り消した画面の移動の aria-busy を html に残すことがあるので、移動中かどうかは Visit で見る
    return Turbo.navigator.currentVisit?.state === "started" ||
      document.querySelector("form[aria-busy=true], turbo-frame[aria-busy=true], .item-list--dragging") !== null
  }
}
