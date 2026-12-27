import { Controller } from "@hotwired/stimulus"

const MESSAGE = "通信できませんでした。電波のよいところで、もう一度お試しください。"

// 通信が切れていて操作を送れなかったときに知らせる（Turbo は何も表示しない）。
// メッセージは、次に通信できたときに消す。
export default class extends Controller {
  static targets = [ "messages" ]

  failed({ target }) {
    // リンクの先読みの失敗では出さない。画面の移動の失敗はブラウザーが表示する
    if (!target.matches?.("form, turbo-frame")) return

    this.clear()
    this.message = document.createElement("p")
    this.message.className = "flash flash--alert"
    this.message.setAttribute("role", "alert")
    this.message.setAttribute("data-turbo-temporary", "")
    this.message.textContent = MESSAGE
    this.messagesTarget.prepend(this.message)
  }

  clear() {
    this.message?.remove()
    this.message = null
  }
}
