#!/usr/bin/env bash
# Construye una app web hecha con Node (React con Vite o Create React App, Next.js, Vue, etc.)
# para publicarla en una subcarpeta de GitHub Pages: todas las rutas quedan relativas.
set -euo pipefail
APP="$1"; SALIDA="$2"
cd "$APP"
dep() { node -e "const p=require('./package.json');const d={...p.dependencies,...p.devDependencies};process.exit(d['$1']?0:1)"; }
script() { node -e "const p=require('./package.json');process.exit(p.scripts&&p.scripts['$1']?0:1)"; }

echo "▶ App web con Node $(node -v)"
if [ -f package-lock.json ]; then npm ci --no-audit --no-fund || npm install --no-audit --no-fund
else npm install --no-audit --no-fund; fi

OUT=""
if dep next; then
  echo "▶ Next.js: exportación estática"
  CONF="$(ls next.config.* 2>/dev/null | head -1 || true)"
  if [ -n "$CONF" ]; then
    mv "$CONF" "__original.$CONF"
    BASE="(await import('./__original.$CONF')).default"
  else
    BASE="{}"
  fi
  cat > next.config.mjs <<JS
const base = $BASE
const conf = typeof base === 'function' ? await base('phase-production-build', {}) : base
export default { ...conf, output: 'export', trailingSlash: true, images: { ...(conf.images || {}), unoptimized: true } }
JS
  npx next build
  OUT=out
elif dep vite; then
  echo "▶ Vite"
  npx vite build --base ./ --outDir __codeaula_dist
  OUT=__codeaula_dist
elif dep react-scripts; then
  echo "▶ Create React App"
  PUBLIC_URL=. npx react-scripts build
  OUT=build
elif script build; then
  echo "▶ npm run build"
  npm run build
  for d in dist build out public; do [ -f "$d/index.html" ] && OUT=$d && break; done
fi
[ -n "$OUT" ] && [ -f "$OUT/index.html" ] || { echo "No se encontró el index.html construido (¿tu package.json tiene un script \"build\"?)"; exit 1; }
cp -r "$OUT"/. "$SALIDA"/
# Rutas absolutas (/_next/…, /assets/…) → relativas a cada archivo
node "$(dirname "$0")/rutas-relativas.mjs" "$SALIDA"
echo "▶ App construida desde $OUT"
