// Looks like a link, but does nothing yet, because its page is not built.
// When the page exists, change <Later> to <Link to="/address">.
export default function Later({ children, ...props }) {
  return <a {...props}>{children}</a>
}
