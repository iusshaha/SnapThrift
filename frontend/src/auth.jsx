// Who is logged in. Any page can ask with useAuth().
import { createContext, useContext, useEffect, useState } from 'react'
import { api } from './api.js'

const AuthContext = createContext(null)

export function AuthProvider({ children }) {
  const [user, setUser] = useState(null)
  const [ready, setReady] = useState(false) // false until we know whether someone is logged in

  useEffect(() => {
    // The login cookie cannot be read by scripts, so ask the backend.
    api('/me')
      .then(setUser)
      .catch(() => setUser(null))
      .finally(() => setReady(true))
  }, [])

  async function logIn(form) {
    setUser(await api('/auth/login', { method: 'POST', body: form }))
  }

  async function logOut() {
    await api('/auth/logout', { method: 'POST' })
    setUser(null)
  }

  return <AuthContext value={{ user, ready, logIn, logOut }}>{children}</AuthContext>
}

// oxlint-disable-next-line react/only-export-components
export const useAuth = () => useContext(AuthContext)
