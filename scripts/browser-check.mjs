// Open the running web app in a real (headless) browser, the way a person would, and keep
// the evidence: a screenshot at a phone width and a desktop width, and a Playwright trace you
// can step through afterwards.
//
//   node scripts/browser-check.mjs <url> <output-folder>
//
// Fails if the page logs a console error, throws, or scrolls sideways at phone width.
// Open the trace with:  cd web && npx playwright show-trace <output-folder>/trace.zip
// (or drop the file on https://trace.playwright.dev, which runs in your browser).
import { mkdirSync } from 'node:fs'
import { createRequire } from 'node:module'
import { join } from 'node:path'

const require = createRequire(new URL('../web/package.json', import.meta.url))
const { chromium } = require('playwright')

const [url, out] = process.argv.slice(2)
if (!url || !out) {
  console.error('usage: node scripts/browser-check.mjs <url> <output-folder>')
  process.exit(2)
}
mkdirSync(out, { recursive: true })

let browser
try {
  browser = await chromium.launch()
} catch (e) {
  console.error('FAIL no headless browser. Install it once with:')
  console.error('  cd web && npx playwright install --with-deps chromium')
  console.error(String(e.message).split('\n')[0])
  process.exit(1)
}

const problems = []
const context = await browser.newContext()
await context.tracing.start({ screenshots: true, snapshots: true })

for (const [name, width] of [['phone', 375], ['desktop', 1280]]) {
  const page = await context.newPage()
  await page.setViewportSize({ width, height: 900 })
  page.on('console', (m) => { if (m.type() === 'error') problems.push(`${name}: console error: ${m.text()}`) })
  page.on('pageerror', (e) => problems.push(`${name}: page error: ${e.message}`))
  await page.goto(url, { waitUntil: 'networkidle' })
  const sideways = await page.evaluate(() => document.documentElement.scrollWidth > window.innerWidth)
  if (sideways) problems.push(`${name}: the page scrolls sideways at ${width}px`)
  const file = join(out, `home-${name}-${width}.png`)
  await page.screenshot({ path: file, fullPage: true })
  console.log(`ok   screenshot ${file}`)
  await page.close()
}

await context.tracing.stop({ path: join(out, 'trace.zip') })
await browser.close()
console.log(`ok   trace ${join(out, 'trace.zip')}`)

for (const p of problems) console.log(`FAIL ${p}`)
process.exit(problems.length ? 1 : 0)
