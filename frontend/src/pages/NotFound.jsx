import { MapPin } from 'lucide-react'
import { Link } from 'react-router'
import { useTitle } from '../hooks.js'

export default function NotFound() {
  useTitle('Page not found')
  return (
    <div className="page">
      <section className="empty">
        <span><MapPin size={28} aria-hidden="true" /></span>
        <h1>Page not found</h1>
        <p>The address may be wrong, or the page has been removed.</p>
        <Link className="button" to="/">Go home</Link>
      </section>
    </div>
  )
}
