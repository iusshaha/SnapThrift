import Picture from '../components/Picture.jsx'
import { useTitle } from '../hooks.js'

export default function About() {
  useTitle('About SnapThrift')
  return (
    <div className="page about">
      <div className="text">
        <h1>About SnapThrift</h1>
        <p className="lead">
          SnapThrift is a marketplace for secondhand clothes in Nepal, where you can search with a photo as well as with words.
        </p>
        <section>
          <h2>Why photo search</h2>
          <p>
            It is hard to find a specific piece of clothing when you have to guess the words a seller used. With a photo,
            you show what you are looking for instead of describing it.
          </p>
        </section>
        <section>
          <h2>How buying works</h2>
          <p>
            You place an order on SnapThrift, then arrange the handover with the seller by phone. Checkout is simulated:
            SnapThrift takes no payment and delivers nothing.
          </p>
        </section>
        <section>
          <h2>What to check yourself</h2>
          <p>
            Sellers describe the condition of their own clothes. SnapThrift does not inspect items, so look at every photo
            and ask the seller before you agree.
          </p>
        </section>
        <section>
          <h2>About the project</h2>
          <p>
            SnapThrift is a final year university project. It compares photo search with word search to learn which one
            helps buyers find relevant clothes faster.
          </p>
        </section>
      </div>
      <div className="about-photos" aria-hidden="true">
        {['tan-bomber', 'stripe-knit', 'paisley-dress', 'brown-boots'].map((name) => <Picture key={name} name={name} />)}
      </div>
    </div>
  )
}
