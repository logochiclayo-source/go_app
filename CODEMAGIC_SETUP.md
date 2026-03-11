# Configuración Codemagic – Error "Directory was not found"

## Causa del error

El paso **"Install Flutter dependencies"** usa la **Project path** configurada en la app. Si esa ruta no existe en el repo (por ejemplo `go_app` cuando el proyecto está en la raíz), aparece: **"Directory was not found"**.

## Solución en la web de Codemagic

1. Entra en **codemagic.io** y abre tu aplicación **go_app**.
2. Ve a **Settings** (Configuración) de la app — pestaña o menú lateral.
3. En la sección **Build**, busca el desplegable **"Project path"**.
4. **Ponlo en raíz del repositorio:**
   - Elige **"."** (punto),  
   - o la opción que signifique **"repository root"** / raíz del repo.
5. Si ves un botón **"Rescan"** al lado, haz clic para que vuelva a detectar los proyectos y luego elige de nuevo **"."**.
6. **Guarda** los cambios.
7. Vuelve a lanzar un build: **Start new build**.

## Comprobar la estructura del repo en GitHub

En la **raíz** del repositorio debe estar:

- `pubspec.yaml`
- `lib/`
- `assets/`
- `codemagic.yaml`

Si en la raíz solo hay **una carpeta** (por ejemplo `go_app/`) y dentro está `pubspec.yaml`, entonces en Codemagic **Project path** debe ser **`go_app`** (no ".").

## Usar el workflow del `codemagic.yaml`

Como alternativa, puedes usar solo el workflow definido en el repo:

1. Al hacer **Start new build**, en el cuadro de configuración busca el desplegable de **Workflow**.
2. Elige **"Build Flutter Android APK (GO)"** (workflow del `codemagic.yaml`).
3. No uses **"Default Workflow"** para este proyecto si sigue fallando.

Así el build lo controla solo el `codemagic.yaml` y no depende de la Project path del editor.
