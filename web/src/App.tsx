import { useEffect, useState, type FormEvent } from 'react'
import { createIssue, listIssues, type Issue } from './api'

export default function App() {
  const [issues, setIssues] = useState<Issue[]>([])
  const [title, setTitle] = useState('')
  const [error, setError] = useState<string | null>(null)

  async function refresh() {
    try {
      setIssues(await listIssues())
    } catch (e) {
      setError((e as Error).message)
    }
  }

  useEffect(() => {
    refresh()
  }, [])

  async function onSubmit(e: FormEvent) {
    e.preventDefault()
    try {
      await createIssue(title)
      setTitle('')
      setError(null)
      await refresh()
    } catch (err) {
      setError((err as Error).message)
    }
  }

  return (
    <main>
      <h1>Issues</h1>
      <form onSubmit={onSubmit}>
        <input aria-label="Issue title" placeholder="What needs doing?" value={title} onChange={(e) => setTitle(e.target.value)} />
        <button type="submit">Add</button>
      </form>
      {error && <p role="alert" className="error">{error}</p>}
      <ul aria-label="Issues">
        {issues.map((issue) => (
          <li key={issue.id}>#{issue.id} {issue.title}</li>
        ))}
      </ul>
    </main>
  )
}
