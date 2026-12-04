// A tiny JSON-file store for issues. Deliberately simple: the point of this repo
// is the workflow around the code, not the code.
import { readFileSync, writeFileSync, existsSync, mkdirSync } from 'node:fs';
import { dirname } from 'node:path';

export function createStore(file) {
  function load() {
    if (!existsSync(file)) return { nextId: 1, issues: [] };
    return JSON.parse(readFileSync(file, 'utf8'));
  }
  function save(data) {
    mkdirSync(dirname(file), { recursive: true });
    writeFileSync(file, JSON.stringify(data, null, 2));
  }
  return {
    list() {
      return load().issues;
    },
    create({ title }) {
      const clean = typeof title === 'string' ? title.trim() : '';
      if (!clean) throw new Error('title is required');
      const data = load();
      const issue = { id: data.nextId++, title: clean, createdAt: new Date().toISOString() };
      data.issues.push(issue);
      save(data);
      return issue;
    },
  };
}
