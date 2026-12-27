import { Controller } from "@hotwired/stimulus"

// 追加欄に入力がある間は、フォームを data-turbo-permanent にして、
// 品物を選んだときなどのページの更新（morph）で入力中の文字が消えないようにする。
// 追加するときは外す（追加後の更新で欄が空になる）。通信できず追加できなかったときは戻す。
export default class extends Controller {
  static targets = [ "input" ]

  disconnect() {
    this.release()
  }

  protect() {
    this.element.toggleAttribute("data-turbo-permanent", this.inputTarget.value !== "")
  }

  release() {
    this.element.removeAttribute("data-turbo-permanent")
  }

  restore({ detail: { error } }) {
    if (error) this.protect()
  }
}
