import react from '@vitejs/plugin-react'
import { defineConfig } from 'vitest/config'

// The API runs on 8080 unless API_URL says otherwise. Both the dev server and the
// preview server forward /api to it.
const proxy = { '/api': process.env.API_URL ?? 'http://127.0.0.1:8080' }

export default defineConfig({
  plugins: [react()],
  server: { host: '127.0.0.1', proxy },
  preview: { proxy },
  test: {
    environment: 'jsdom',
  },
})
