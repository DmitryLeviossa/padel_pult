import { Controller } from "@hotwired/stimulus"

const SWIPE_MIN_DISTANCE = 50

export default class extends Controller {
  static values = { interval: { type: Number, default: 10000 } }

  connect() {
    this.currentIndex = 0
    this.timer = null
    this.swipeStartX = null
    this.onTouchStart = (event) => this.trackTouchStart(event)
    this.onTouchEnd = (event) => this.trackTouchEnd(event)
    this.onTouchCancel = () => { this.swipeStartX = null }
    document.addEventListener("touchstart", this.onTouchStart, { passive: true })
    document.addEventListener("touchend", this.onTouchEnd, { passive: true })
    document.addEventListener("touchcancel", this.onTouchCancel, { passive: true })
    this.init()

    const matchesEl = this.element.querySelector("#tournament_matches")
    if (matchesEl) {
      this.observer = new MutationObserver(() => {
        const saved = this.currentIndex
        clearInterval(this.timer)
        this.init()
        if (saved < this.slides.length) this.showSlide(saved)
      })
      this.observer.observe(matchesEl, { childList: true })
    }
  }

  disconnect() {
    clearInterval(this.timer)
    this.observer?.disconnect()
    document.removeEventListener("touchstart", this.onTouchStart)
    document.removeEventListener("touchend", this.onTouchEnd)
    document.removeEventListener("touchcancel", this.onTouchCancel)
  }

  init() {
    this.slides = Array.from(this.element.querySelectorAll("[data-slide]"))
    this.dotsEl = this.element.querySelector("#slide-dots")
    this.titleEl = this.element.querySelector("#slide-title")

    if (this.slides.length === 0) return

    this.buildDots()
    this.showSlide(0)
    this.scheduleAutoplay()
  }

  buildDots() {
    if (!this.dotsEl) return
    this.dotsEl.innerHTML = ""
    if (this.slides.length <= 1) return
    this.slides.forEach((_, i) => {
      const dot = document.createElement("span")
      dot.className = "slide-dot"
      dot.addEventListener("click", () => {
        this.showSlide(i)
        this.scheduleAutoplay()
      })
      this.dotsEl.appendChild(dot)
    })
  }

  showSlide(idx) {
    this.currentIndex = idx
    this.slides.forEach((s, i) => { s.style.display = i === idx ? "block" : "none" })
    if (this.titleEl) {
      this.titleEl.textContent = this.slides[idx]?.dataset.slideTitle || ""
    }
    const dots = this.dotsEl?.querySelectorAll(".slide-dot") || []
    dots.forEach((d, i) => d.classList.toggle("active", i === idx))
  }

  next() {
    if (!this.slides?.length) return
    this.showSlide((this.currentIndex + 1) % this.slides.length)
  }

  prev() {
    if (!this.slides?.length) return
    this.showSlide((this.currentIndex - 1 + this.slides.length) % this.slides.length)
  }

  scheduleAutoplay() {
    clearInterval(this.timer)
    this.timer = null
    if (this.slides.length > 1) {
      this.timer = setInterval(() => this.next(), this.intervalValue)
    }
  }

  trackTouchStart(event) {
    if (event.touches.length !== 1 || event.target.closest("a, button, input, textarea, select, .slide-dot")) {
      this.swipeStartX = null
      return
    }

    const touch = event.touches[0]
    this.swipeStartX = touch.clientX
    this.swipeStartY = touch.clientY
    this.swipeScrollEl = this.horizontalScroller(event.target)
    this.swipeScrollLeft = this.swipeScrollEl ? this.swipeScrollEl.scrollLeft : 0
  }

  trackTouchEnd(event) {
    if (this.swipeStartX == null || event.touches.length > 0) return

    const touch = event.changedTouches[0]
    const dx = touch.clientX - this.swipeStartX
    const dy = touch.clientY - this.swipeStartY
    const scrollEl = this.swipeScrollEl
    const scrollLeft = this.swipeScrollLeft
    this.swipeStartX = null
    this.swipeScrollEl = null

    if (!this.slides || this.slides.length <= 1) return
    if (Math.abs(dx) < SWIPE_MIN_DISTANCE || Math.abs(dx) <= Math.abs(dy)) return
    if (scrollEl && Math.abs(scrollEl.scrollLeft - scrollLeft) > 6) return

    this.scheduleAutoplay()
    if (dx < 0) this.next()
    else this.prev()
  }

  horizontalScroller(node) {
    let el = node instanceof Element ? node : node?.parentElement
    while (el && el !== document.body) {
      const overflowX = getComputedStyle(el).overflowX
      if ((overflowX === "auto" || overflowX === "scroll") && el.scrollWidth > el.clientWidth + 4) {
        return el
      }
      el = el.parentElement
    }
    return null
  }
}
