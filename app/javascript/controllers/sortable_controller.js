import { Controller } from "@hotwired/stimulus"
import { updatePage } from "controllers/refresh_controller"

// PC でのドラッグ＆ドロップによる並べ替えとグループ分け。
// 取っ手（.item__handle）をつかんだときだけ品物をドラッグできる。
// 取っ手はマウスなどの細かいポインターがある環境でのみ表示する（CSS）。
export default class extends Controller {
  static targets = [ "item", "group", "gap" ]

  disconnect() {
    this.release()
    this.cancelRefresh()
  }

  grab(event) {
    // 前の並べ替えの保存とページの更新が終わるまでは、次のドラッグを始めさせない
    if (this.busy) return

    this.release()
    this.grabbed = event.currentTarget.closest(".item")
    this.grabbed.draggable = true
    // ドラッグせずにボタンを離したときは元に戻す（ドラッグ中は mouseup が来ないので end で戻す）
    document.addEventListener("mouseup", this.release)
  }

  release = () => {
    document.removeEventListener("mouseup", this.release)
    if (this.grabbed) this.grabbed.draggable = false
    this.grabbed = null
  }

  // ページの更新が終わったとき（turbo:load）
  ready() {
    this.busy = false
    if (this.origin) this.#rememberOrigin(this.origin.item)
  }

  // ほかの操作の送信や画面の移動が始まったら、表示の更新はそちらに任せる
  cancelRefresh() {
    this.request?.abort()
  }

  start(event) {
    // 中のリンクなどから伝わってきた dragstart では並べ替えない
    if (event.target !== event.currentTarget) return

    this.dragged = event.currentTarget
    this.dropped = false
    this.#rememberOrigin(this.dragged)
    event.dataTransfer.effectAllowed = "move"
    event.dataTransfer.setData("text/plain", this.dragged.dataset.itemId)
    requestAnimationFrame(() => this.element.classList.add("item-list--dragging"))
    this.dragged.classList.add("item--dragging")

    this.element.addEventListener("dragover", this.over)
    this.element.addEventListener("drop", this.drop)
  }

  end() {
    if (!this.dragged) return

    this.element.removeEventListener("dragover", this.over)
    this.element.removeEventListener("drop", this.drop)
    this.element.classList.remove("item-list--dragging")
    this.dragged.classList.remove("item--dragging")
    this.release()
    this.#clearGap()

    if (!this.dropped) {
      this.#putBack()
      this.#refresh()
    }
    this.dragged = null
  }

  over = (event) => {
    if (!this.dragged) return
    event.preventDefault()
    event.dataTransfer.dropEffect = "move"

    const gap = event.target.closest(".item-list__gap")
    if (gap) {
      this.#highlightGap(gap)
      return
    }
    this.#clearGap()

    const item = event.target.closest(".item")
    if (item && item !== this.dragged) {
      const { top, height } = item.getBoundingClientRect()
      const after = event.clientY > top + height / 2
      item.parentElement.insertBefore(this.dragged, after ? item.nextSibling : item)
      return
    }

    const group = event.target.closest(".item-list__group")
    if (group && !group.contains(this.dragged)) {
      group.appendChild(this.dragged)
    }
  }

  drop = async (event) => {
    if (!this.dragged) return
    event.preventDefault()
    this.dropped = true
    this.busy = true

    try {
      const response = await this.#save(this.dragged)
      if (!response.ok) throw new Error(`HTTP ${response.status}`)
    } catch (error) {
      console.error(error)
      this.#putBack()
      alert("並べ替えを保存できませんでした。もう一度お試しください。")
    } finally {
      this.#refresh()
    }
  }

  #save(item) {
    if (this.activeGap) {
      return this.#request("POST", "/groups", { item_id: item.dataset.itemId, position: this.activeGap.dataset.position })
    } else {
      const group = item.closest(".item-list__group")
      const position = Array.from(group.children).indexOf(item)
      return this.#request("PATCH", item.dataset.positionUrl, { group_id: group.dataset.groupId, position })
    }
  }

  // over が保存の前に品物を動かすので、保存しなかったときに戻せるようにしておく
  #rememberOrigin(item) {
    this.origin = { item, group: item.parentElement, next: item.nextSibling }
  }

  #putBack() {
    const { item, group, next } = this.origin
    group?.insertBefore(item, next)
  }

  #highlightGap(gap) {
    if (this.activeGap === gap) return
    this.#clearGap()
    this.activeGap = gap
    gap.classList.add("item-list__gap--active")
  }

  #clearGap() {
    this.activeGap?.classList.remove("item-list__gap--active")
    this.activeGap = null
  }

  #request(method, url, body) {
    return fetch(url, {
      method,
      headers: {
        "Content-Type": "application/json",
        "Accept": "text/html",
        "X-CSRF-Token": document.querySelector("meta[name=csrf-token]")?.content
      },
      body: JSON.stringify(body)
    })
  }

  async #refresh() {
    // 保存を待つ間に別の画面へ移っていたら、その画面を更新で上書きしない
    if (!this.element.isConnected) return

    this.busy = true
    this.request = new AbortController()
    if (!await updatePage(this.request)) this.busy = false
  }
}
