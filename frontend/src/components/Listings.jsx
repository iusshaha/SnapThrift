import { Store } from 'lucide-react'
import { CONDITIONS, price } from '../words.js'
import Later from './Later.jsx'

function Card({ item }) {
  return (
    <li className="card">
      <Later>
        <span className="card-photo"><img src={item.photo} alt="" loading="lazy" /></span>
        <strong className="one-line">{item.title}</strong>
        <span className="muted one-line">Size {item.size}, {CONDITIONS[item.condition].toLowerCase()}</span>
        <span className="muted one-line seller"><Store size={14} aria-hidden="true" /> {item.seller}</span>
        <span className="card-price">
          <b className="price">{price(item.price_npr)}</b>
          {item.status === 'available' && <span className="available">Available</span>}
        </span>
      </Later>
    </li>
  )
}

export default function Listings({ items, className = '' }) {
  return <ul className={`listings ${className}`}>{items.map((item) => <Card key={item.id} item={item} />)}</ul>
}
