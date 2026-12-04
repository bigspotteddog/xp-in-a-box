import { afterEach, expect, test, vi } from 'vitest'
import { cleanup, render, screen } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import App from './App'

afterEach(() => {
  cleanup()
  vi.unstubAllGlobals()
})

function json(body: unknown, status = 200) {
  return Promise.resolve(new Response(JSON.stringify(body), { status, headers: { 'Content-Type': 'application/json' } }))
}

test('lists the issues from the API', async () => {
  vi.stubGlobal('fetch', vi.fn(() => json([{ id: 1, title: 'Fix the login page', description: null, createdAt: '2026-01-01T00:00:00Z' }])))
  render(<App />)
  expect(await screen.findByText('#1 Fix the login page')).toBeTruthy()
})

test('shows an error when the title is empty', async () => {
  vi.stubGlobal('fetch', vi.fn((_url: string, init?: RequestInit) => (init?.method === 'POST' ? json({}, 400) : json([]))))
  render(<App />)
  await userEvent.click(screen.getByRole('button', { name: 'Add' }))
  expect((await screen.findByRole('alert')).textContent).toBe('A title is required.')
})
