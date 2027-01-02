// Every address of the website, and the page it opens.
import { useEffect } from 'react'
import { Route, Routes, useLocation, useNavigationType } from 'react-router'
import Layout from './components/Layout.jsx'
import About from './pages/About.jsx'
import Home from './pages/Home.jsx'
import HowItWorks from './pages/HowItWorks.jsx'
import Login from './pages/Login.jsx'
import NotFound from './pages/NotFound.jsx'
import Register from './pages/Register.jsx'

export default function App() {
  const { pathname } = useLocation()
  const howOpened = useNavigationType() // 'POP' is the Back or Forward button

  // A new page starts at the top. Going back keeps the place where you were.
  useEffect(() => {
    if (howOpened !== 'POP') window.scrollTo(0, 0)
  }, [pathname, howOpened])

  return (
    <Routes>
      <Route path="/login" element={<Login />} />
      <Route path="/register" element={<Register />} />

      {/* These pages share the header and footer */}
      <Route element={<Layout />}>
        <Route index element={<Home />} />
        <Route path="/about" element={<About />} />
        <Route path="/how-it-works" element={<HowItWorks />} />
        <Route path="*" element={<NotFound />} />
      </Route>
    </Routes>
  )
}
