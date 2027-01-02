import { Check } from 'lucide-react'
import Later from '../components/Later.jsx'
import Picture from '../components/Picture.jsx'
import Snap from '../components/Snap.jsx'
import { useTitle } from '../hooks.js'

const STEPS = [
  [
    'Take or upload a photo',
    'Use your camera, drag a picture in, or choose one you saved. JPEG, PNG and WebP files up to 10 MB work.',
    <Snap key="a"><Picture name="my-photo" /></Snap>,
  ],
  [
    'Crop to one item',
    'Drag the corners until only the clothing you want is inside the frame. This keeps other clothes and the background out of the search.',
    <Snap key="b" className="inside"><Picture name="my-photo" /></Snap>,
  ],
  [
    'SnapThrift compares the picture',
    'The photo is turned into a list of numbers that describes how it looks. Those numbers are compared with the photos on every available listing.',
    ['my-photo', 'denim-shirt-1'].map((name) => <Picture key={name} name={name} />),
  ],
  [
    'Look through the results',
    'Similar clothes come first. Use the same filters as word search: type, size, condition and price.',
    ['denim-shirt-1', 'denim-shirt-5', 'denim-shirt-4'].map((name) => <Picture key={name} name={name} />),
  ],
]

export default function HowItWorks() {
  useTitle('How visual search works')
  return (
    <div className="page how">
      <div>
        <h1>How visual search works</h1>
        <p className="muted">Show SnapThrift what you like and it looks for clothes that look similar.</p>
      </div>
      <ol>
        {STEPS.map(([title, text, image], n) => (
          <li key={title}>
            <div className="step-picture" aria-hidden="true">{image}</div>
            <div><h2>{n + 1}. {title}</h2><p>{text}</p></div>
          </li>
        ))}
      </ol>
      <div className="notes">
        <section>
          <h3>Take a better photo</h3>
          <ul>
            {['Lay the item flat or hang it up', 'Use daylight and avoid strong shadows', 'Keep only one item in the frame']
              .map((tip) => <li key={tip}><Check size={20} aria-hidden="true" /> {tip}</li>)}
          </ul>
        </section>
        <section>
          <h3>Your photo stays private</h3>
          <p>Your search photo is deleted as soon as the search ends. It is never shown to sellers or added to a listing.</p>
          <Later className="link">Read the privacy policy</Later>
        </section>
        <section>
          <h3>What it cannot tell</h3>
          <p>
            Photo search looks at appearance only. It cannot judge the condition, fabric, size or brand. Read the listing
            for those.
          </p>
        </section>
      </div>
    </div>
  )
}
