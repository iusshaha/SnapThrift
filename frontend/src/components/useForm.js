import { useState } from 'react'

// Sends a form and keeps its state: what is wrong, and whether it is still busy.
// send gets the values of the form by the names of its inputs.
export function useForm(send, check = () => ({})) {
  const [fields, setFields] = useState({})
  const [message, setMessage] = useState('')
  const [busy, setBusy] = useState(false)

  async function submit(event) {
    event.preventDefault()
    const form = event.target
    const values = Object.fromEntries(new FormData(form))
    const wrong = check(values)
    setFields(wrong)
    setMessage('')
    if (Object.keys(wrong).length) return showFirst(form, wrong)
    setBusy(true)
    try {
      await send(values)
    } catch (error) {
      setFields(error.fields ?? {})
      setMessage(error.message)
      showFirst(form, error.fields ?? {})
    } finally {
      setBusy(false)
    }
  }

  return { fields, message, busy, submit }
}

// Put the cursor in the first field that needs fixing.
function showFirst(form, wrong) {
  const first = [...form.elements].find((input) => input.name in wrong)
  first?.focus()
}
