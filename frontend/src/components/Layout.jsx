// The header, footer and phone menu around most pages.
import { Camera, House, Shirt, User } from 'lucide-react'
import { Link, NavLink, Outlet } from 'react-router'
import { useAuth } from '../auth.jsx'
import Later from './Later.jsx'
import Logo from './Logo.jsx'
import SearchBox from './SearchBox.jsx'

function Header() {
  const { user, ready, logOut } = useAuth()

  return (
    <header className="header">
      <Logo />
      <nav className="header-links" aria-label="Main">
        <Later>Browse</Later>
        <NavLink to="/how-it-works">How visual search works</NavLink>
      </nav>
      <div className="header-search"><SearchBox withPhoto /></div>
      {/* Wait until we know, so "Log in" does not flash for someone who is logged in */}
      <div className="header-account">
        {ready && user && (
          <>
            <span className="avatar" title={user.full_name}>{user.full_name[0].toUpperCase()}</span>
            <button className="log-in" onClick={logOut}>Log out</button>
          </>
        )}
        {ready && !user && (
          <>
            <Link className="log-in" to="/login">Log in</Link>
            <Link className="button register" to="/register">Register</Link>
          </>
        )}
      </div>
    </header>
  )
}

function Footer() {
  return (
    <footer className="footer">
      <div>
        <Logo />
        <p>A final year university project. No payment is taken.</p>
      </div>
      <nav aria-label="About">
        <Link to="/about">About SnapThrift</Link>
        <Link to="/how-it-works">How visual search works</Link>
        <Later>Terms and conditions</Later>
        <Later>Privacy policy</Later>
      </nav>
    </footer>
  )
}

// On a phone, this menu at the bottom replaces the links in the header.
function PhoneMenu() {
  return (
    <nav className="phone-menu" aria-label="Phone menu">
      <NavLink to="/" end><span><House size={22} aria-hidden="true" /></span>Home</NavLink>
      <Later><span><Shirt size={22} aria-hidden="true" /></span>Browse</Later>
      <Later className="photo-tab"><span><Camera size={22} aria-hidden="true" /></span>Photo search</Later>
      <Link to="/login"><span><User size={22} aria-hidden="true" /></span>Account</Link>
    </nav>
  )
}

export default function Layout() {
  return (
    <>
      <a className="skip" href="#content">Skip to the content</a>
      <Header />
      {/* Outlet is the place where the page itself appears */}
      <main id="content"><Outlet /></main>
      <Footer />
      <PhoneMenu />
    </>
  )
}
