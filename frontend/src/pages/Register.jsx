import { Link, Navigate, useNavigate } from 'react-router'
import { api } from '../api.js'
import { useAuth } from '../auth.jsx'
import AuthPage from '../components/AuthPage.jsx'
import Field from '../components/Field.jsx'
import Problem from '../components/Problem.jsx'
import { useForm } from '../components/useForm.js'
import { useTitle } from '../hooks.js'

// Only what the backend cannot know. It checks the rest, and its errors show at the same fields.
const check = (values) =>
  values.password !== values.repeat ? { repeat: 'The two passwords are not the same.' } : {}

export default function Register() {
  useTitle('Register')
  const { user } = useAuth()
  const navigate = useNavigate()
  const { fields, message, busy, submit } = useForm(async (values) => {
    await api('/auth/register', {
      method: 'POST',
      body: {
        full_name: values.full_name,
        email: values.email,
        password: values.password,
        terms_accepted: values.terms_accepted === 'on',
      },
    })
    navigate('/login', { state: { registered: values.email } })
  }, check)

  if (user) return <Navigate to="/" replace />

  return (
    <AuthPage title="Create your account" text="You can buy and sell with the same account.">
      <form onSubmit={submit} noValidate>
        {message && <Problem>{message}</Problem>}
        <Field label="Full name" name="full_name" autoComplete="name" maxLength={100} error={fields.full_name} />
        <Field label="Email" name="email" type="email" autoComplete="email" error={fields.email} />
        <Field
          label="Password" name="password" type="password" autoComplete="new-password" help="8 characters or more"
          error={fields.password}
        />
        <Field label="Repeat password" name="repeat" type="password" autoComplete="new-password" error={fields.repeat} />
        <div>
          <label className="check top">
            <input type="checkbox" name="terms_accepted" aria-invalid={Boolean(fields.terms_accepted)} />
            <span>I agree to the terms and conditions and have read the privacy policy.</span>
          </label>
          {fields.terms_accepted && <p className="note wrong-text" role="alert">{fields.terms_accepted}</p>}
        </div>
        <button className="button wide" disabled={busy}>{busy ? 'Creating your account…' : 'Register'}</button>
      </form>
      <p className="other">Already registered? <Link to="/login">Log in</Link></p>
    </AuthPage>
  )
}
