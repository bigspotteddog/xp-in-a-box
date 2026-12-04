import { test } from 'node:test';
import assert from 'node:assert/strict';
import { mkdtempSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { createApp } from '../src/server.js';

async function withServer(fn) {
  const server = createApp({ dataFile: join(mkdtempSync(join(tmpdir(), 'api-')), 'issues.json') });
  await new Promise(r => server.listen(0, r));
  const base = `http://127.0.0.1:${server.address().port}`;
  try { await fn(base); } finally { server.close(); }
}

test('POST then GET returns the new issue', () => withServer(async (base) => {
  const created = await fetch(`${base}/api/issues`, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ title: 'First' }) });
  assert.equal(created.status, 201);
  const list = await (await fetch(`${base}/api/issues`)).json();
  assert.deepEqual(list.map(i => i.title), ['First']);
}));

test('POST without a title is a 400', () => withServer(async (base) => {
  const res = await fetch(`${base}/api/issues`, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: '{}' });
  assert.equal(res.status, 400);
}));
