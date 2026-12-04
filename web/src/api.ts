export type Issue = {
  id: number
  title: string
  description: string | null
  createdAt: string
}

export async function listIssues(): Promise<Issue[]> {
  const res = await fetch('/api/issues')
  if (!res.ok) throw new Error(`Could not load issues (${res.status})`)
  return res.json()
}

export async function createIssue(title: string): Promise<Issue> {
  const res = await fetch('/api/issues', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ title }),
  })
  if (!res.ok) throw new Error(res.status === 400 ? 'A title is required.' : `Could not save the issue (${res.status})`)
  return res.json()
}
