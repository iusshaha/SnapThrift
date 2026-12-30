import react from '@vitejs/plugin-react'
import { defineConfig } from 'vite'

// https://vite.dev/config/
export default defineConfig({
  plugins: [react()],
  server: {
    port: 5173,
    strictPort: true, // the backend will only accept changes from this address
    // The website asks for /api/..., and Vite passes it on to the backend.
    proxy: { '/api': 'http://127.0.0.1:8000' },
  },
})
