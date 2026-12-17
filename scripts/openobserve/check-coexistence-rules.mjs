#!/usr/bin/env node
// Coexistence gate (issue #18148), derived from rename-map.json instead of a hand-kept list:
// re-applies every rule tagged "COEXISTENCE" to the shipped native and ObjC-facing sources and fails
// if any line would still change, i.e. an identifier the rules own is still un-prefixed. A symbol
// upstream adds later that no rule names is NOT caught here; check-symbol-clash.sh is the net for it.
//   usage: check-coexistence-rules.mjs <file>...   (paths relative to the repo root)
import fs from 'fs'
import path from 'path'
import { fileURLToPath } from 'url'

const HERE = path.dirname(fileURLToPath(import.meta.url))
const { rules } = JSON.parse(fs.readFileSync(path.join(HERE, 'rename-map.json'), 'utf8'))
const owned = rules
  .filter((r) => (r.why || '').startsWith('COEXISTENCE'))
  .map((r) => ({
    ...r,
    matcher: r.regex ? new RegExp(r.regex, 'g') : null,
    scope: r.files ? new RegExp(r.files) : null,
  }))

// Same line exemptions as rebrand.mjs: upstream attribution lines and `rebrand:keep` lines.
const EXEMPT = /software developed at Datadog|Copyright\b[^\n]*\bDatadog, Inc\.|rebrand:keep/

let bad = 0
for (const file of process.argv.slice(2)) {
  let text
  try {
    const buf = fs.readFileSync(file)
    if (buf.includes(0)) continue
    text = buf.toString('utf8')
  } catch {
    continue
  }
  text.split('\n').forEach((line, i) => {
    if (EXEMPT.test(line)) return
    for (const r of owned) {
      if (r.scope && !r.scope.test(file)) continue
      const next = r.matcher ? line.replace(r.matcher, r.to) : line.split(r.literal).join(r.to)
      if (next !== line) {
        console.log(`${file}:${i + 1}: still matches coexistence rule ${JSON.stringify(r.regex || r.literal)}: ${line.trim()}`)
        bad++
        break
      }
    }
  })
}
if (bad) {
  console.log(`total: ${bad}`)
  process.exit(1)
}
