// Every request to the backend goes through here.

// The backend answers every error as { message, fields }. This carries both to the page.
export class ApiError extends Error {
  constructor(status, message, fields = {}) {
    super(message)
    this.status = status
    this.fields = fields
  }
}

export async function api(path, { method = 'GET', body, signal } = {}) {
  let response
  try {
    response = await fetch(`/api${path}`, {
      method,
      signal,
      headers: body ? { 'Content-Type': 'application/json' } : undefined,
      body: body ? JSON.stringify(body) : undefined,
    })
  } catch (error) {
    if (error.name === 'AbortError') throw error
    throw new ApiError(0, 'You seem to be offline. Check your connection, then try again.')
  }
  if (response.status === 204) return null
  const answer = await response.json().catch(() => null)
  if (!response.ok || !answer) {
    throw new ApiError(
      response.status,
      answer?.message ?? 'SnapThrift is not answering. Try again in a moment.',
      answer?.fields,
    )
  }
  return answer
}
