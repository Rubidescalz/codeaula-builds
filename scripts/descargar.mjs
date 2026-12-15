// Etapa 1: descarga el proyecto desde Supabase y decide cómo compilarlo.
import { mkdirSync, writeFileSync, appendFileSync } from 'node:fs'
import { dirname, join, normalize } from 'node:path'
import { getProject, setBuild, downloadBundle } from './supabase.mjs'

const id = process.env.PROJECT_ID
const out = 'fuentes'

function safeWrite(rel, data) {
  const p = normalize(rel).replace(/^(\.\.(\/|\\|$))+/, '')
  if (!p || p.startsWith('/') || p.includes('..')) throw new Error(`Ruta no válida en el proyecto: ${rel}`)
  const full = join(out, p)
  mkdirSync(dirname(full), { recursive: true })
  writeFileSync(full, data)
}

try {
  const p = await getProject(id)
  if (!p) throw new Error('El proyecto no existe')
  await setBuild(id, { build_status: 'compilando', build_log: '' })
  mkdirSync(out, { recursive: true })

  let tipo
  if (p.bundle_path) {
    tipo = 'paquete'
    writeFileSync(join(out, 'paquete.zip'), await downloadBundle(p.bundle_path))
  } else if (p.language === 'python' && /^\s*(import\s+pygame|from\s+pygame)/m.test(p.code || '')) {
    tipo = 'pygame'
    safeWrite('main.py', p.code)
  } else if (p.language === 'cpp') {
    tipo = 'cpp'
    safeWrite(/^\s*#\s*include\s*<iostream>|std::|\bclass\b|\bnamespace\b/m.test(p.code) ? 'main.cpp' : 'main.c', p.code)
  } else {
    throw new Error('Este proyecto no necesita compilarse para la web (se ejecuta directamente en CodeAula).')
  }
  for (const f of p.files || []) safeWrite(f.path, f.b64 ? Buffer.from(f.b64, 'base64') : f.text || '')

  console.log(`Proyecto ${id}: tipo "${tipo}", ${(p.files || []).length} archivo(s) adicionales`)
  appendFileSync(process.env.GITHUB_OUTPUT || '/dev/null', `tipo=${tipo}\n`)
} catch (e) {
  console.error('❌ ' + e.message)
  try { await setBuild(id, { build_status: 'error', build_log: e.message }) } catch { /* ignorar */ }
  process.exit(1)
}
