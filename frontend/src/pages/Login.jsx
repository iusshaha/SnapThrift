import { Link, Navigate, useLocation } from 'react-router'
import { useAuth } from '../auth.jsx'
import AuthPage from '../components/AuthPage.jsx'
import Field from '../components/Field.jsx'
import Problem from '../components/Problem.jsx'
import { useForm } from '../components/useForm.js'
import { useTitle } from '../hooks.js'

export default function Login() {
  useTitle('Log in')
  const { user, logIn } = useAuth()
  const { state } = useLocation()
  const { fields, message, busy, submit } = useForm((values) =>
    logIn({ email: values.email, password: values.password, remember_me: values.remember === 'on' }))

  if (user) return <Navigate to="/" replace />

  return (
    <AuthPage title="Log in" text="One account for buying and selling.">
      {state?.registered && <p className="done" role="status">Your account is ready. Log in to start.</p>}
      <form onSubmit={submit} noValidate>
        {message && <Problem>{message}</Problem>}
        <Field
          label="Email" name="email" type="email" autoComplete="email" defaultValue={state?.registered}
          error={fields.email}
        />
        <Field
          label="Password" name="password" type="password" autoComplete="current-password" error={fields.password}
        />
        <label className="check"><input type="checkbox" name="remember" /> Keep me logged in</label>
        <button className="button wide" disabled={busy}>{busy ? 'Logging in…' : 'Log in'}</button>
      </form>
      <p className="other">New to SnapThrift? <Link to="/register">Register</Link></p>
    </AuthPage>
  )
}
