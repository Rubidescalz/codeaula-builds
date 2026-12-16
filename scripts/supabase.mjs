// Acceso mínimo a Supabase con la clave de servicio (solo en las etapas 1 y 3)
const URL_ = (process.env.SUPABASE_URL || '').replace(/\/$/, '')
const KEY = process.env.SUPABASE_SERVICE_KEY || ''
if (!URL_ || !KEY) { console.error('Faltan los secretos SUPABASE_URL y SUPABASE_SERVICE_KEY'); process.exit(1) }
// Clave nueva (sb_secret_…): solo en "apikey". Clave antigua service_role (eyJ…): también en Authorization.
const headers = KEY.startsWith('eyJ') ? { apikey: KEY, Authorization: `Bearer ${KEY}` } : { apikey: KEY }

export async function getProject(id) {
  const r = await fetch(`${URL_}/rest/v1/projects?id=eq.${id}&select=id,language,code,files,bundle_path`, { headers })
  if (!r.ok) throw new Error(`Supabase respondió ${r.status}: ${await r.text()}`)
  return (await r.json())[0] || null
}

export async function setBuild(id, data) {
  const r = await fetch(`${URL_}/rest/v1/projects?id=eq.${id}`, {
    method: 'PATCH',
    headers: { ...headers, 'Content-Type': 'application/json', Prefer: 'return=minimal' },
    body: JSON.stringify({ ...data, build_at: new Date().toISOString() }),
  })
  if (!r.ok) throw new Error(`No se pudo actualizar el estado (${r.status}): ${await r.text()}`)
}

export async function downloadBundle(path) {
  const r = await fetch(`${URL_}/storage/v1/object/paquetes/${path.split('/').map(encodeURIComponent).join('/')}`, { headers })
  if (!r.ok) throw new Error(`No se pudo descargar el paquete (${r.status})`)
  return new Uint8Array(await r.arrayBuffer())
}
