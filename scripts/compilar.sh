#!/usr/bin/env bash
# Etapa 2: compila el proyecto a WebAssembly. Resultado en ./salida (index.html + archivos).
set -euo pipefail
TIPO="${1:-}"
RAIZ="$(pwd)"
mkdir -p salida
echo "▶ Tipo de proyecto: $TIPO"

case "$TIPO" in
  cpp)
    cd fuentes
    mapfile -t FUENTES < <(find . -type f \( -name '*.cpp' -o -name '*.cc' -o -name '*.c' \) | sort)
    [ "${#FUENTES[@]}" -gt 0 ] || { echo "No hay archivos .c o .cpp"; exit 1; }
    FLAGS=(-O2 -sASYNCIFY -sALLOW_MEMORY_GROWTH=1 -sFORCE_FILESYSTEM=1 -sEXIT_RUNTIME=1 -Wno-unused-command-line-argument)
    LIBS=()
    if grep -rqE '#\s*include\s*[<"]raylib\.h[>"]' .; then
      echo "▶ Usa raylib $RAYLIB_VERSION"
      if [ ! -f "$RAIZ/raylib-web/libraylib.a" ]; then
        git clone -q --depth 1 -b "$RAYLIB_VERSION" https://github.com/raysan5/raylib.git "$RAIZ/raylib-src"
        make -s -C "$RAIZ/raylib-src/src" PLATFORM=PLATFORM_WEB EMSDK_PATH="${EMSDK:-}" -B
        mkdir -p "$RAIZ/raylib-web"
        cp "$RAIZ"/raylib-src/src/{libraylib.a,raylib.h,raymath.h,rlgl.h} "$RAIZ/raylib-web/"
      fi
      LIBS+=(-I"$RAIZ/raylib-web" "$RAIZ/raylib-web/libraylib.a" -sUSE_GLFW=3 -sGL_ENABLE_GET_PROC_ADDRESS -DPLATFORM_WEB)
    fi
    if grep -rqE '#\s*include\s*[<"](SDL2/)?SDL\.h[>"]' .; then echo "▶ Usa SDL2"; LIBS+=(-sUSE_SDL=2); fi
    if grep -rqE 'SDL_image\.h' .; then LIBS+=(-sUSE_SDL_IMAGE=2 '-sSDL2_IMAGE_FORMATS=["png","jpg","bmp"]'); fi
    if grep -rqE 'SDL_ttf\.h' .; then LIBS+=(-sUSE_SDL_TTF=2); fi
    if grep -rqE 'SDL_mixer\.h' .; then LIBS+=(-sUSE_SDL_MIXER=2); fi
    # Imágenes, sonidos, fuentes… se empaquetan con las mismas rutas que usa el programa
    PRELOAD=()
    mkdir -p ../recursos
    while IFS= read -r f; do mkdir -p "../recursos/$(dirname "$f")"; cp "$f" "../recursos/$f"; done < <(find . -type f ! \( -name '*.c' -o -name '*.cc' -o -name '*.cpp' -o -name '*.h' -o -name '*.hpp' \) | sed 's|^\./||')
    if [ -n "$(ls -A ../recursos)" ]; then PRELOAD=(--preload-file ../recursos@/); fi
    echo "▶ emcc ${FUENTES[*]}"
    emcc "${FUENTES[@]}" "${FLAGS[@]}" "${LIBS[@]}" "${PRELOAD[@]}" --shell-file "$RAIZ/plantillas/shell.html" -o "$RAIZ/salida/index.html"
    ;;

  pygame)
    cd fuentes
    [ -f main.py ] || { echo "Falta main.py"; exit 1; }
    if ! grep -q 'asyncio' main.py; then
      echo "⚠️ Para la web, el bucle del juego debe ser asíncrono: usa  async def main():  …  await asyncio.sleep(0)  y  asyncio.run(main())"
    fi
    python -m pygbag --build --ume_block 0 .
    cp -r build/web/. "$RAIZ/salida/"
    ;;

  paquete)
    mkdir -p paquete
    unzip -q -o fuentes/paquete.zip -d paquete
    find paquete -type l -delete
    PKG="$(find paquete -name package.json -not -path '*/node_modules/*' -printf '%d %p\n' | sort -n | head -1 | cut -d' ' -f2-)"
    if [ -n "$PKG" ]; then
      # Código fuente de una app web (React, Vite, Next.js…): se instala y se construye aquí
      bash "$RAIZ/scripts/web-node.sh" "$(dirname "$PKG")" "$RAIZ/salida"
    else
      INDEX="$(find paquete -name index.html -printf '%d %p\n' | sort -n | head -1 | cut -d' ' -f2-)"
      [ -n "$INDEX" ] || { echo "El .zip no tiene un index.html (exporta tu juego para la web: Unity WebGL, Godot Web, etc.)"; exit 1; }
      cp -r "$(dirname "$INDEX")"/. salida/
    fi
    if find salida -name '*.br' | grep -q .; then
      echo "⚠️ El paquete usa archivos .br (compresión Brotli). En Unity usa Compression Format: Disabled o activa Decompression Fallback."
    fi
    ;;

  *)
    echo "Tipo desconocido: $TIPO"; exit 1 ;;
esac

TAM=$(du -sm "$RAIZ/salida" | cut -f1)
echo "▶ Tamaño publicado: ${TAM} MB"
[ "$TAM" -le 200 ] || { echo "El resultado supera 200 MB"; exit 1; }
[ -f "$RAIZ/salida/index.html" ] || { echo "No se generó index.html"; exit 1; }
echo "✅ Compilación terminada"
