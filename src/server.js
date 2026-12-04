import { createServer } from 'node:http';
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { join, dirname } from 'node:path';
import { createStore } from './store.js';

const root = dirname(dirname(fileURLToPath(import.meta.url)));

export function createApp({ dataFile = join(root, 'data', 'issues.json') } = {}) {
  const store = createStore(dataFile);

  function send(res, status, body, type = 'application/json') {
    res.writeHead(status, { 'Content-Type': type });
    res.end(type === 'application/json' ? JSON.stringify(body) : body);
  }

  async function readJson(req) {
    let raw = '';
    for await (const chunk of req) raw += chunk;
    return raw ? JSON.parse(raw) : {};
  }

  return createServer(async (req, res) => {
    try {
      const url = new URL(req.url, 'http://localhost');
      if (req.method === 'GET' && url.pathname === '/') {
        return send(res, 200, readFileSync(join(root, 'public', 'index.html'), 'utf8'), 'text/html; charset=utf-8');
      }
      if (req.method === 'GET' && url.pathname === '/api/issues') {
        return send(res, 200, store.list());
      }
      if (req.method === 'POST' && url.pathname === '/api/issues') {
        try {
          return send(res, 201, store.create(await readJson(req)));
        } catch (err) {
          return send(res, 400, { error: err.message });
        }
      }
      return send(res, 404, { error: 'not found' });
    } catch (err) {
      return send(res, 500, { error: 'server error' });
    }
  });
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const port = Number(process.env.PORT || 3000);
  createApp({ dataFile: process.env.DATA_FILE }).listen(port, () => {
    console.log(`Listening on http://localhost:${port}`);
  });
}
