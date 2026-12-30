// A clothing photo from public/photos. It only decorates the page, so screen readers skip it (alt="").
export default function Picture({ name }) {
  return <img src={`/photos/${name}.jpg`} alt="" />
}
