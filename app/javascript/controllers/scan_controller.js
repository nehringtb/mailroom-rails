import { Controller } from "@hotwired/stimulus"

// Scan screen helpers:
// - Barcode scanners "type" the tracking number and press Enter; move on to the
//   name field instead of submitting a half-filled form.
// - "Auto fill" looks the name up in People and fills in box # and stop.
export default class extends Controller {
  static targets = ["tracking", "firstName", "lastName", "box", "stop", "personId", "choices"]
  static values = { lookupUrl: String }

  trackingScanned(event) {
    event.preventDefault()
    this.firstNameTarget.focus()
  }

  autofillOnEnter(event) {
    event.preventDefault()
    this.autofill()
  }

  namesChanged() {
    this.personIdTarget.value = ""
  }

  async autofill() {
    const first = this.firstNameTarget.value.trim()
    const last = this.lastNameTarget.value.trim()
    if (!first && !last) {
      this.showMessage("Type a first or last name to look up.")
      return
    }
    const url = new URL(this.lookupUrlValue, window.location.origin)
    url.searchParams.set("first_name", first)
    url.searchParams.set("last_name", last)

    let people
    try {
      const response = await fetch(url, { headers: { Accept: "application/json" } })
      if (!response.ok) throw new Error(response.statusText)
      people = await response.json()
    } catch (error) {
      this.showMessage("Lookup failed. Fill in the box # and stop by hand.")
      return
    }

    if (people.length === 0) {
      this.showMessage("No one was found by that name.")
    } else if (people.length === 1) {
      this.select(people[0])
    } else {
      this.showChoices(people)
    }
  }

  select(person) {
    this.firstNameTarget.value = person.first_name
    this.lastNameTarget.value = person.last_name
    this.boxTarget.value = person.box_number || ""
    if (person.stop_id) this.stopTarget.value = String(person.stop_id)
    this.personIdTarget.value = person.id
    this.showMessage(`Selected ${person.first_name} ${person.last_name}${person.stop_name ? ` (${person.stop_name})` : ""}.`)
  }

  showMessage(text) {
    this.choicesTarget.replaceChildren()
    const p = document.createElement("p")
    p.className = "muted"
    p.textContent = text
    this.choicesTarget.append(p)
  }

  showChoices(people) {
    this.choicesTarget.replaceChildren()
    const p = document.createElement("p")
    p.textContent = people.length >= 25 ? "Showing the first 25 matches. Type more of the name to narrow it, or choose one:" : `${people.length} people match. Choose one:`
    this.choicesTarget.append(p)
    const list = document.createElement("div")
    list.className = "choice-list"
    for (const person of people) {
      const button = document.createElement("button")
      button.type = "button"
      button.className = "secondary"
      button.textContent = [`${person.last_name}, ${person.first_name}`, person.box_number && `box ${person.box_number}`, person.stop_name]
        .filter(Boolean).join(" · ")
      button.addEventListener("click", () => this.select(person))
      list.append(button)
    }
    this.choicesTarget.append(list)
    list.querySelector("button")?.focus()
  }
}
