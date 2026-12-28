import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"

// PC でのドラッグ＆ドロップによる並べ替えとグループ分け。
// 取っ手（.item__handle）をつかんだときだけ品物をドラッグできる。
// 取っ手はマウスなどの細かいポインターがある環境でのみ表示する（CSS）。
export default class extends Controller {
  static targets = [ "item", "group", "gap" ]

  disconnect() {
    this.release()
  }

  grab(event) {
    // 前の並べ替えの保存が終わるまでは、次のドラッグを始めさせない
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
    if (this.origin) this.#rememberOrigin(this.origin.item)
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
      this.#finish()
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
    const { dragged: item, activeGap: gap } = this

    try {
      const response = await this.#save(item, gap)
      if (!response.ok) throw new Error(`HTTP ${response.status}`)

      // このあとの更新は取りやめになることがあるので、次のドロップがずれないように、ここで一覧を保存した内容に合わせる
      if (gap) this.#addGroup((await response.json()).id, item, gap)
      this.#removeEmptyGroups()
    } catch (error) {
      console.error(error)
      this.#putBack()
      alert("並べ替えを保存できませんでした。もう一度お試しください。")
    } finally {
      this.busy = false
      this.#finish()
    }
  }

  #save(item, gap) {
    if (gap) {
      return this.#request("POST", "/groups", { item_id: item.dataset.itemId, position: this.gapTargets.indexOf(gap) })
    } else {
      const group = item.closest(".item-list__group")
      const position = Array.from(group.children).indexOf(item)
      return this.#request("PATCH", item.dataset.positionUrl, { group_id: group.dataset.groupId, position })
    }
  }

  #addGroup(id, item, gap) {
    const group = this.groupTargets[0].cloneNode()
    group.dataset.groupId = id
    group.append(item)
    gap.after(group, gap.cloneNode())
  }

  #removeEmptyGroups() {
    for (const group of this.groupTargets.filter((group) => !group.children.length)) {
      group.nextElementSibling.remove()
      group.remove()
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

  #finish() {
    // 保存を待つ間に画面を移っていたら、「戻る」で保存前の一覧が出ないようにする
    if (!this.element.isConnected) Turbo.cache.clear()

    // 戻った先の画面にも届くように、一覧の要素ではなく document に知らせる
    this.dispatch("finish", { target: document })
  }
}
