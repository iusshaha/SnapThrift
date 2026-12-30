// A photo inside the corner frame. Use it only for photo search.
export default function Snap({ children, className = '' }) {
  return (
    <div className={`snap ${className}`}>
      {children}
      <i /><i /><i /><i />
    </div>
  )
}
