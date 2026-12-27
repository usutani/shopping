import { Controller } from "@hotwired/stimulus"

// 編集欄を開いている間は、品物のフレームを data-turbo-permanent にして、
// 他の品物を選んだときなどのページの更新（morph）で編集中の内容が消えないようにする。
// 保存・削除・キャンセルで編集欄を閉じるときは外す（どれもページ全体を更新する）。
// 通信できず保存や削除ができなかったときは戻す。
export default class extends Controller {
  connect() {
    this.frame = this.element.closest("turbo-frame")
    this.protect()
  }

  disconnect() {
    this.release()
  }

  protect() {
    this.frame.setAttribute("data-turbo-permanent", "")
  }

  restore({ detail: { error } }) {
    if (error) this.protect()
  }

  release() {
    this.frame?.removeAttribute("data-turbo-permanent")
  }
}
