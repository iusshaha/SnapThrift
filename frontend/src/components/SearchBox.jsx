import { Camera, Search } from 'lucide-react'
import Later from './Later.jsx'

// Word search. withPhoto adds the button for photo search beside it. Searching itself is not built yet.
export default function SearchBox({ withPhoto = false }) {
  return (
    <div className="search-area">
      <form className="search-box" role="search" onSubmit={(event) => event.preventDefault()}>
        <Search size={20} aria-hidden="true" />
        <input
          name="words" type="search" maxLength={200} aria-label="Search with words" placeholder="Try “denim shirt”"
        />
        <button className="button small">Search</button>
      </form>
      {withPhoto && <Later className="button photo"><Camera size={20} aria-hidden="true" /> Search with a photo</Later>}
    </div>
  )
}
