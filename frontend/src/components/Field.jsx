import { CircleAlert, Eye, EyeOff } from 'lucide-react'
import { useId, useState } from 'react'

// A label with its input, help text and error. Passwords get a button to show them.
export default function Field({ label, error, help, type = 'text', ...input }) {
  const id = useId()
  const [shown, setShown] = useState(false)
  const isPassword = type === 'password'
  const note = error || help

  return (
    <div className={`field ${error ? 'wrong' : ''}`}>
      <label htmlFor={id}>{label}</label>
      <div className="input">
        <input
          id={id} type={isPassword && shown ? 'text' : type} aria-invalid={Boolean(error)}
          aria-describedby={note ? `${id}-note` : undefined} {...input}
        />
        {isPassword && (
          <button type="button" onClick={() => setShown(!shown)} aria-label={shown ? 'Hide password' : 'Show password'}>
            {shown ? <EyeOff size={20} /> : <Eye size={20} />}
          </button>
        )}
      </div>
      {note && (
        <p className="note" id={`${id}-note`}>
          {error && <CircleAlert size={18} aria-hidden="true" />}
          {note}
        </p>
      )}
    </div>
  )
}
