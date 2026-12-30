import { useEffect } from 'react'

// The name in the browser tab.
export function useTitle(title) {
  useEffect(() => {
    document.title = title ? `${title} | SnapThrift` : 'SnapThrift'
  }, [title])
}
