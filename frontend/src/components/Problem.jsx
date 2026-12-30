import { CircleAlert } from 'lucide-react'

// Something went wrong, shown above a form.
export default function Problem({ children }) {
  return (
    <div className="problem" role="alert">
      <CircleAlert size={22} aria-hidden="true" />
      <p>{children}</p>
    </div>
  )
}
