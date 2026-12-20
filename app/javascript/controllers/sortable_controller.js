import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"

// PC でのドラッグ＆ドロップによる並べ替えとグループ分け。
// 取っ手（.item__handle）をつかんだときだけ品物をドラッグできる。
// 取っ手はマウスなどの細かいポインターがある環境でのみ表示する（CSS）。
export default class extends Controller {
  static targets = [ "item", "group", "gap" ]

  grab(event) {
    event.currentTarget.closest(".item").draggable = true
  }

  start(event) {
    this.dragged = event.currentTarget
    this.dropped = false
    event.dataTransfer.effectAllowed = "move"
    event.dataTransfer.setData("text/plain", this.dragged.dataset.itemId)
    requestAnimationFrame(() => this.element.classList.add("list--dragging"))
    this.dragged.classList.add("item--dragging")

    this.element.addEventListener("dragover", this.over)
    this.element.addEventListener("drop", this.drop)
  }

  end() {
    this.element.removeEventListener("dragover", this.over)
    this.element.removeEventListener("drop", this.drop)
    this.element.classList.remove("list--dragging")
    this.dragged.classList.remove("item--dragging")
    this.dragged.draggable = false
    this.#clearGap()

    if (!this.dropped) this.#refresh()
    this.dragged = null
  }

  over = (event) => {
    if (!this.dragged) return
    event.preventDefault()
    event.dataTransfer.dropEffect = "move"

    const gap = event.target.closest(".gap")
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

    const group = event.target.closest(".group")
    if (group && !group.contains(this.dragged)) {
      group.appendChild(this.dragged)
    }
  }

  drop = async (event) => {
    if (!this.dragged) return
    event.preventDefault()
    this.dropped = true

    const item = this.dragged
    if (this.activeGap) {
      await this.#request("POST", "/groups", { item_id: item.dataset.itemId, position: this.activeGap.dataset.position })
    } else {
      const group = item.closest(".group")
      const position = Array.from(group.children).indexOf(item)
      await this.#request("PATCH", item.dataset.positionUrl, { group_id: group.dataset.groupId, position })
    }
    this.#refresh()
  }

  #highlightGap(gap) {
    if (this.activeGap === gap) return
    this.#clearGap()
    this.activeGap = gap
    gap.classList.add("gap--active")
  }

  #clearGap() {
    this.activeGap?.classList.remove("gap--active")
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

  #refresh() {
    Turbo.visit(window.location.href, { action: "replace" })
  }
}
