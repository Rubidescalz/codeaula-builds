#!/usr/bin/env bash
# Etapa 3: copia ./salida a builds/<id>/ en la rama gh-pages (GitHub Pages) y la sube.
# Varios proyectos pueden publicarse a la vez: si otro subió antes, se reintenta.
set -euo pipefail
: "${PROJECT_ID:?}" "${GITHUB_REPOSITORY:?}" "${GH_TOKEN:?}"
DIR=pages
rm -rf "$DIR"
URL="${REMOTE_URL:-https://x-access-token:${GH_TOKEN}@github.com/${GITHUB_REPOSITORY}.git}"
if git ls-remote --exit-code --heads "$URL" gh-pages >/dev/null 2>&1; then
  git clone -q --depth 1 --branch gh-pages "$URL" "$DIR"
else
  mkdir "$DIR" && git -C "$DIR" init -q -b gh-pages && git -C "$DIR" remote add origin "$URL"
  cp index.html "$DIR/index.html"
fi
cd "$DIR"
git config user.name "CodeAula" && git config user.email "codeaula@users.noreply.github.com"
touch .nojekyll
for intento in 1 2 3 4 5 6; do
  rm -rf "builds/$PROJECT_ID" && mkdir -p "builds/$PROJECT_ID"
  cp -r ../salida/. "builds/$PROJECT_ID/"
  git add -A
  git commit -q -m "Publicar proyecto $PROJECT_ID" || { echo "Sin cambios"; exit 0; }
  if git push -q origin gh-pages; then echo "✅ Subido a gh-pages"; exit 0; fi
  echo "Otro proyecto se publicó al mismo tiempo; reintento ($intento)…"
  sleep $((intento * 3))
  git fetch -q --depth 1 origin gh-pages && git reset -q --hard origin/gh-pages
done
echo "No se pudo publicar"; exit 1
