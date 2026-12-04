import { test } from 'node:test';
import assert from 'node:assert/strict';
import { mkdtempSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { createStore } from '../src/store.js';

const freshStore = () => createStore(join(mkdtempSync(join(tmpdir(), 'store-')), 'issues.json'));

test('creates an issue with an id and a trimmed title', () => {
  const store = freshStore();
  const issue = store.create({ title: '  Fix the login page  ' });
  assert.equal(issue.id, 1);
  assert.equal(issue.title, 'Fix the login page');
  assert.deepEqual(store.list().map(i => i.id), [1]);
});

test('rejects an empty title', () => {
  assert.throws(() => freshStore().create({ title: '   ' }), /title is required/);
});
