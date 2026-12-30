// The frame of the log in and register pages: a form, with clothing photos beside it on a computer.
import Logo from './Logo.jsx'

const PHOTOS = [['tweed-jacket', 'flared-jeans', 'green-shirt'], ['olive-dress', 'cable-knit', 'brown-boots']]

export default function AuthPage({ title, text, children }) {
  return (
    <div className="auth">
      <div className="auth-side">
        <header><Logo /></header>
        <main>
          <h1>{title}</h1>
          {text && <p className="muted">{text}</p>}
          {children}
        </main>
      </div>
      <div className="auth-photos" aria-hidden="true">
        {PHOTOS.map((column) => (
          <div key={column[0]}>{column.map((name) => <img key={name} src={`/photos/${name}.jpg`} alt="" />)}</div>
        ))}
      </div>
    </div>
  )
}
