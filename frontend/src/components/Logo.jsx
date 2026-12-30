import { Link } from 'react-router'

// The corner frame is the sign for photo search, also in the logo.
export default function Logo() {
  return (
    <Link to="/" className="logo">
      <svg viewBox="0 0 36 36" fill="none" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
        <g stroke="var(--terracotta)" strokeWidth="3">
          <path d="M1.5 11V6.5a5 5 0 0 1 5-5H11M25 1.5h4.5a5 5 0 0 1 5 5V11" />
          <path d="M34.5 25v4.5a5 5 0 0 1-5 5H25M11 34.5H6.5a5 5 0 0 1-5-5V25" />
        </g>
        <path
          transform="translate(7.2 6.5) scale(.9)"
          stroke="currentColor"
          strokeWidth="2.6"
          d="M9.6 6.6A2.5 2.5 0 1 1 12 9.4V11.4L2.9 17.2A1.2 1.2 0 0 0 3.5 19.4H20.5A1.2 1.2 0 0 0 21.1 17.2L12 11.4"
        />
      </svg>
      SnapThrift
    </Link>
  )
}
