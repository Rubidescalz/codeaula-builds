// Etapa 3: avisa a CodeAula el resultado (listo + dirección del juego, o error + registro).
import { existsSync, readFileSync } from 'node:fs'
import { setBuild } from './supabase.mjs'

const id = process.env.PROJECT_ID
const ok = process.env.RESULTADO === 'success'
const log = existsSync('compilacion.log') ? readFileSync('compilacion.log', 'utf8') : ''
const tail = log.split('\n').filter((l) => l.trim()).slice(-60).join('\n').slice(-6000)

// Dirección de GitHub Pages: variable PAGES_URL o https://usuario.github.io/repositorio/
const [owner, repo] = (process.env.GITHUB_REPOSITORY || '/').split('/')
const base = (process.env.PAGES_URL || (repo.toLowerCase() === `${owner.toLowerCase()}.github.io`
  ? `https://${owner.toLowerCase()}.github.io/` : `https://${owner.toLowerCase()}.github.io/${repo}/`)).replace(/\/?$/, '/')
const url = `${base}builds/${id}/index.html`

async function esperarPublicacion() {
  // GitHub Pages tarda unos segundos en publicar: esperamos hasta 4 minutos
  for (let i = 0; i < 24; i++) {
    try { const r = await fetch(url + '?v=' + Date.now(), { method: 'HEAD' }); if (r.ok) return true } catch { /* reintentar */ }
    await new Promise((r) => setTimeout(r, 10000))
  }
  return false
}

if (process.env.RESULTADO === 'cancelled') {
  // Se canceló porque llegó una compilación más nueva del mismo proyecto: esa dará el resultado
  console.log('↷ Compilación reemplazada por una más nueva; no se cambia el estado')
  process.exit(0)
}

if (ok) {
  const listo = await esperarPublicacion()
  await setBuild(id, {
    build_status: 'listo',
    build_url: url,
    build_log: (listo ? '' : 'Publicado; GitHub Pages aún lo está procesando (puede tardar un par de minutos).\n') + tail,
  })
  console.log('✅ Publicado en ' + url)
} else {
  await setBuild(id, { build_status: 'error', build_log: (tail || 'La compilación falló.') + `\n\nDetalle completo: ${process.env.RUN_URL}` })
  console.log('❌ Compilación con errores')
}
