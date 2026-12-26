const LocalClock = {
  mounted() {
    this.formatter = new Intl.DateTimeFormat("en-GB", {
      hour: "2-digit",
      minute: "2-digit",
      hour12: false,
      timeZone: this.el.dataset.timezone,
    })
    this.updateClock()
    this.timer = window.setInterval(() => this.updateClock(), 1000)
  },

  destroyed() {
    window.clearInterval(this.timer)
  },

  updateClock() {
    const now = new Date()
    const time = this.el.querySelector("time")
    time.textContent = this.formatter.format(now)
    time.dateTime = now.toISOString()
  },
}

export const hooks = {
  LocalClock,
}

// <.time> (OpsCenter.Ui.TimeComponents): the server renders UTC; this shows
// the viewer's local time and keeps UTC in the tooltip. Call once at start:
//
//   import {hooks, localTimes} from "../../deps/ops_center_ui/priv/js/hooks.js"
//   localTimes()
//
// It needs no id and no phx-hook: it rewrites every time[data-local-time]
// on load and again whenever LiveView patches the page.
const pad = (n) => String(n).padStart(2, "0")

const localText = (el) => {
  const date = new Date(el.dateTime)
  if (Number.isNaN(date.getTime())) return null
  const day = `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}`
  switch (el.dataset.localTime) {
    case "datetime":
      return `${day} ${pad(date.getHours())}:${pad(date.getMinutes())}`
    case "date":
      return day
    default:
      return null // relative text stays as the server wrote it
  }
}

const localize = (root) => {
  root.querySelectorAll("time[data-local-time]").forEach((el) => {
    const text = localText(el)
    if (text !== null && el.textContent !== text) el.textContent = text
  })
}

export const localTimes = (root = document) => {
  localize(root)
  new MutationObserver(() => localize(root)).observe(root.body || root, {
    childList: true,
    subtree: true,
    characterData: true,
  })
}
