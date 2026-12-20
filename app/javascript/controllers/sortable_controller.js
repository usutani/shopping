import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"

// PC でのドラッグ＆ドロップによる並べ替えとグループ分け。
// 取っ手（.item__handle）をつかんだときだけ品物をドラッグできる。
// 取っ手はマウスなどの細かいポインターがある環境でのみ表示する（CSS）。
export default class extends Controller {
  static targets = [ "item", "group", "gap" ]

  grab(event) {
    const item = event.currentTarget.closest(".item")
    item.draggable = true
    // ドラッグせずにボタンを離したときは元に戻す（ドラッグ中は mouseup が来ない）
    document.addEventListener("mouseup", () => { item.draggable = false }, { once: true })
  }

  start(event) {
    // 中のリンクなどから伝わってきた dragstart では並べ替えない
    if (event.target !== event.currentTarget) return

    this.dragged = event.currentTarget
    this.dropped = false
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
    this.dragged.draggable = false
    this.#clearGap()

    if (!this.dropped) this.#refresh()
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

    try {
      const response = await this.#save(this.dragged)
      if (!response.ok) throw new Error(`HTTP ${response.status}`)
    } catch (error) {
      console.error(error)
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

  #refresh() {
    Turbo.visit(window.location.href, { action: "replace" })
  }
}
