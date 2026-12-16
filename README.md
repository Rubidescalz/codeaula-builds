# CodeAula · Compilador a WebAssembly

Este repositorio compila los proyectos de CodeAula que necesitan convertirse para la web y los publica en **GitHub Pages**:

| Tipo de proyecto | Cómo se compila |
|---|---|
| **C / C++ con raylib** | Emscripten + raylib 5.5 para la web |
| **C / C++ con SDL2** (y SDL_image, SDL_ttf, SDL_mixer) | Emscripten |
| **Python con Pygame** | pygbag |
| **Juego ya exportado** (.zip con `index.html`: Unity WebGL, Godot Web, Blazor…) | Se publica tal cual |
| **App web con Node** (.zip con `package.json`: React, Vite, Next.js, con Supabase o Firebase) | `npm install` + build (Vite, Create React App, Next.js con exportación estática u otro script `build`), con rutas relativas |

Todo es **gratis** en un repositorio **público**: GitHub Actions no cobra minutos en repositorios públicos y GitHub Pages es gratuito.

## Cómo funciona
1. En CodeAula, el estudiante guarda su proyecto y CodeAula llama a `/api/build`.
2. Esa función inicia el workflow **construir.yml** de este repositorio. El workflow tiene tres etapas:
   1. **Descargar:** lee el proyecto desde Supabase. Es la única etapa que usa la clave de servicio.
   2. **Compilar:** **no recibe ninguna clave**, así que el código de los estudiantes no puede leerlas.
   3. **Publicar:** sube el resultado a la rama `gh-pages`, en `builds/<id>/`, y le avisa a CodeAula.
3. CodeAula muestra el juego dentro de la página, cargado desde `https://TU-USUARIO.github.io/codeaula-builds/builds/<id>/`. Ese dominio es distinto al de CodeAula, así que el juego queda aislado.

## Configuración (una sola vez, unos 15 minutos)

### 1. Crear el repositorio
1. En GitHub ve a **New repository**.
   - **Nombre:** `codeaula-builds`
   - **Visibilidad:** ⚠️ **Public**. Así Actions y Pages son gratis.
   - No marques "Add a README".
2. Sube el contenido de esta carpeta `builder/`. Debe quedar `.github/` en la raíz del repositorio:
   ```bash
   cd builder
   git init -b main
   git add .
   git commit -m "Compilador de CodeAula"
   git remote add origin https://github.com/TU-USUARIO/codeaula-builds.git
   git push -u origin main
   ```
3. Crea la rama `gh-pages` (ahí se publican los juegos):
   ```bash
   git checkout --orphan gh-pages
   git rm -rf --cached . > /dev/null
   git add index.html
   touch .nojekyll && git add .nojekyll
   git commit -m "Inicio de GitHub Pages"
   git push -u origin gh-pages
   git checkout -f main
   ```

### 2. Activar GitHub Pages y los permisos
- Ve a **Settings → Pages → Build and deployment**:
  - **Source:** *Deploy from a branch*
  - **Branch:** `gh-pages` y carpeta `/ (root)`
  - Presiona **Save**.
- Ve a **Settings → Actions → General → Workflow permissions**, elige **Read and write permissions** y presiona **Save**.

### 3. Agregar los secretos de Supabase
En **Settings → Secrets and variables → Actions → New repository secret**, agrega:

| Nombre | Valor |
|---|---|
| `SUPABASE_URL` | La **Project URL** de Supabase (`https://xxxx.supabase.co`) |
| `SUPABASE_SERVICE_KEY` | La clave **service_role** o **secret** de Supabase (Project Settings → API Keys) |

⚠️ La clave de servicio da control total de la base de datos. Ponla **solo aquí**, como secreto, nunca en Vercel ni en el código. Si usaste la integración de Vercel, es el valor de `SUPABASE_SERVICE_ROLE_KEY` o `SUPABASE_SECRET_KEY`.

### 4. Crear el token para que CodeAula pueda iniciar compilaciones
1. En GitHub ve a **Settings** (de tu cuenta) → **Developer settings → Personal access tokens → Fine-grained tokens → Generate new token**.
2. Configúralo así:
   - **Repository access:** *Only select repositories* → `codeaula-builds`
   - **Permissions → Repository permissions → Actions:** **Read and write**
   - **Expiration:** la fecha que prefieras. Recuerda renovarlo cuando venza.
3. Copia el token.

### 5. Configurar Vercel
En **Vercel → tu proyecto → Settings → Environment Variables**, agrega:

| Nombre | Valor |
|---|---|
| `GITHUB_BUILD_TOKEN` | el token del paso 4 |
| `GITHUB_BUILD_REPO` | `TU-USUARIO/codeaula-builds` |

Luego ve a **Deployments → ⋯ → Redeploy**.

### 6. Actualizar Supabase
En **SQL Editor**, ejecuta `supabase/actualizar-fase2-compilador.sql`. Agrega el estado de compilación y el almacenamiento para paquetes de hasta 50 MB.

## Probar
Crea un proyecto **C++** con este código y guárdalo:
```c
#include "raylib.h"
int main(void) {
    InitWindow(800, 450, "Mi primer juego");
    SetTargetFPS(60);
    int x = 100;
    while (!WindowShouldClose()) {
        if (IsKeyDown(KEY_RIGHT)) x += 4;
        if (IsKeyDown(KEY_LEFT))  x -= 4;
        BeginDrawing();
        ClearBackground(DARKBLUE);
        DrawCircle(x, 225, 30, ORANGE);
        DrawText("Usa las flechas", 20, 20, 24, RAYWHITE);
        EndDrawing();
    }
    CloseWindow();
    return 0;
}
```
- La **primera** compilación tarda entre 3 y 5 minutos, porque prepara Emscripten y raylib.
- Las siguientes tardan entre 1 y 2 minutos, porque usan caché.
- Puedes ver el avance en la pestaña **Actions** de este repositorio.

## Límites y recomendaciones
- **SDL:** el bucle del juego debe incluir `SDL_Delay(16)`, para que el navegador no se congele.
- **Pygame:** el bucle debe ser asíncrono:
  ```python
  async def main():
      ...
      await asyncio.sleep(0)   # dentro del bucle
  asyncio.run(main())
  ```
- **Unity WebGL:** usa *Compression Format: Disabled* o activa *Decompression Fallback*, porque GitHub Pages no envía las cabeceras de Brotli.
- **Godot 4:** exporta para la Web con *Thread Support* desactivado.
- **No se puede:** Windows Forms, WPF, `windows.h` ni `conio.h` gráfico, porque dependen de Windows.
- **Privacidad:** los juegos publicados en GitHub Pages son públicos para quien tenga la dirección, incluso antes de que el docente los apruebe. En CodeAula solo se muestran los proyectos aprobados.
- **Límites de GitHub:** cada sitio de Pages tiene un límite recomendado de 1 GB. Los resultados de más de 200 MB se rechazan.
