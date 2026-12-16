// Convierte las rutas absolutas de los archivos construidos ("/_next/…", "/assets/…", "/static/…")
// en rutas relativas, para que la app funcione dentro de builds/<id>/ en GitHub Pages.
import { readdirSync, readFileSync, writeFileSync, statSync, existsSync } from 'node:fs'
import { join, relative, dirname, sep } from 'node:path'

const root = process.argv[2]
const tops = readdirSync(root).filter((n) => !n.startsWith('.') && n !== 'index.html')
if (!tops.length) process.exit(0)
const names = tops.map((n) => n.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')).join('|')
// "/_next/x" o '/assets/x' o (/img/x) : solo carpetas/archivos que existen en la raíz construida
const re = new RegExp(`(["'(\`=]\\s*)/((?:${names})(?:[/?#"'\`)\\s]|$))`, 'g')

function walk(d) {
  for (const n of readdirSync(d)) {
    const p = join(d, n)
    if (statSync(p).isDirectory()) walk(p)
    else if (/\.(html?|js|mjs|css|json|txt|webmanifest)$/i.test(n)) fix(p)
  }
}
function fix(file) {
  const up = relative(dirname(file), root).split(sep).join('/')
  const pre = up ? up + '/' : './'
  const s = readFileSync(file, 'utf8')
  // En JS las rutas se usan desde la página (index.html), no desde el archivo: se dejan como "./"
  const prefix = /\.(css)$/i.test(file) ? pre : './'
  const out = s.replace(re, (m, a, rest) => a + prefix + rest)
  if (out !== s) writeFileSync(file, out)
}
if (existsSync(root)) walk(root)
