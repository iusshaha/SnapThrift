import { Camera, Shirt } from 'lucide-react'
import { Link } from 'react-router'
import Later from '../components/Later.jsx'
import Listings from '../components/Listings.jsx'
import Picture from '../components/Picture.jsx'
import SearchBox from '../components/SearchBox.jsx'
import Snap from '../components/Snap.jsx'
import { EXAMPLE_LISTINGS } from '../exampleListings.js'
import { useTitle } from '../hooks.js'

const MATCHES = ['denim-shirt-1', 'denim-shirt-5', 'denim-shirt-4', 'denim-shirt-2']
const TYPES = [
  ['Jackets', 'black-biker'],
  ['Shirts', 'plaid-shirt'],
  ['Knitwear', 'cable-knit'],
  ['Dresses', 'paisley-dress'],
  ['Skirts', 'floral-skirt'],
  ['Trousers', 'flared-jeans'],
  ['Shoes', 'pink-trainers'],
]

function Hero() {
  return (
    <section className="hero">
      <div>
        <h1>Find it with a photo</h1>
        <p>Take a photo of clothing you like and see similar secondhand pieces from sellers in Nepal.</p>
        <div className="hero-buttons">
          <Later className="button photo"><Camera size={20} aria-hidden="true" /> Search with a photo</Later>
          <Link className="button on-dark" to="/how-it-works">How it works</Link>
        </div>
        <p className="label">Or search with words</p>
        <SearchBox />
      </div>
      <div className="hero-photos" aria-hidden="true">
        <Snap><Picture name="my-photo" /></Snap>
        <div>
          <div className="matches">{MATCHES.map((name) => <Picture key={name} name={name} />)}</div>
          <p className="label">Similar listings</p>
        </div>
      </div>
    </section>
  )
}

function Types() {
  return (
    <section>
      <h2>Browse by type</h2>
      <ul className="types">
        {TYPES.map(([type, photo]) => (
          <li key={type}><Later><span><Picture name={photo} /></span><strong>{type}</strong></Later></li>
        ))}
        <li><Later><span><Shirt size={32} aria-hidden="true" /></span><strong>All clothes</strong></Later></li>
      </ul>
    </section>
  )
}

function Steps() {
  return (
    <section>
      <div className="between"><h2>How photo search works</h2><Link className="link" to="/how-it-works">Read more</Link></div>
      <ol className="steps">
        <li>
          <div className="step-picture"><Picture name="my-photo" /></div>
          <h3>1. Add a photo</h3>
          <p className="muted">Use your camera, or upload a picture you saved.</p>
        </li>
        <li>
          <div className="step-picture"><Snap className="inside"><Picture name="my-photo" /></Snap></div>
          <h3>2. Crop to one item</h3>
          <p className="muted">Drag the corners so only the clothing shows.</p>
        </li>
        <li>
          <div className="step-picture three">
            {MATCHES.slice(0, 3).map((name) => <Picture key={name} name={name} />)}
          </div>
          <h3>3. See what is similar</h3>
          <p className="muted">Listings appear with the most similar first. Filter by size, price, type or condition.</p>
        </li>
      </ol>
    </section>
  )
}

export default function Home() {
  useTitle()
  return (
    <>
      <Hero />
      <div className="page home">
        <Types />
        <section>
          <div className="between"><h2>New listings</h2><Later className="link">See all</Later></div>
          <Listings items={EXAMPLE_LISTINGS} className="one-row" />
        </section>
        <Steps />
        <section className="sell">
          <div>
            <h2>Have clothes you no longer wear?</h2>
            <p>
              The same account lets you buy and sell. Add photos, set your price, and your listing goes live straight away.
            </p>
          </div>
          <Later className="button">Start selling</Later>
        </section>
      </div>
    </>
  )
}
