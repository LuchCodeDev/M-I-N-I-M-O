# M-I-N-I-M-O

Tema minimalista para **KDE Plasma 6** (probado en Kubuntu 26.04 con Plasma 6.6 en Wayland).
Un asistente en la terminal configura modo claro u oscuro con 9 tonos de color, acento, fondo
con reloj y monitor del sistema (CPU con su modelo, RAM, gráfica, disco, procesos y tiempo encendido),
íconos Papirus, botones de ventana, cursor, Dolphin, Konsole, barras, menú, buscador, animaciones,
tipografía (Jost para el escritorio, Mononoki para la terminal), terminal (prompt minimalista y resumen
del sistema al abrir Konsole), sonidos y entornos de escritorio.
En el asistente, `0` vuelve al paso anterior. Se puede deshacer en cualquier momento.

## Uso

```bash
bash dist/minimo.sh                 # menú principal
bash dist/minimo.sh --reconfigurar  # cambiar solo algunas opciones
bash dist/minimo.sh --restaurar     # volver a tu configuración de antes de Minimo
bash dist/minimo.sh --fabrica       # restablecer KDE Plasma como recién instalado
bash dist/minimo.sh --help          # todas las opciones sin menú (--acento, --fondo, --si…)
```

`dist/minimo.sh` es un único archivo autocontenido: se puede copiar a otro equipo y ejecutar.
Se genera con `./build.sh` (o `make`). Durante el desarrollo también puedes ejecutar
`bash minimo.sh` en la raíz, que carga `lib/` y `assets/` directamente.

Requisitos: sesión de Plasma 6, `kwriteconfig6`, `kreadconfig6` y `qdbus6`.
Opcionales: `curl` o `wget` (Jost, Mononoki e íconos Papirus), `unzip` o `python3` (Mononoki), `python3` (sonidos),
`rsvg-convert` o ImageMagick (fondo en PNG), `fastfetch` (resumen del sistema en Konsole; si no está, Minimo
descarga la versión oficial en `~/.local/share/minimo/bin`, sin contraseña. También puedes instalarlo con
`sudo apt install fastfetch`).

**Terminal**: el prompt de Minimo muestra usuario (en tu color de acento), máquina y carpeta en una
línea, y escribes en la de abajo; el signo se pone rojo si el último comando falló. Es bash puro, sin
Oh My Bash ni otras dependencias. El resumen (logo, sistema, hardware y colores) solo aparece al abrir
una ventana o pestaña de Konsole y usa su propia configuración (`~/.local/share/minimo/fastfetch.jsonc`),
sin tocar la tuya de `~/.config/fastfetch`. Ambos se cargan desde un bloque marcado al final de
`~/.bashrc`, que se quita al elegir «Mantener el actual» y «No mostrar», o al desinstalar.

El fondo que genera Minimo se guarda en `~/.local/share/wallpapers/Minimo/` (carpeta oculta:
en Dolphin, Ctrl+H). Solo existe si eliges un fondo de Minimo y no «Mantener mi fondo actual».

## Estructura

```
minimo.sh            punto de entrada en modo desarrollo (carga lib/ y assets/)
build.sh             genera dist/minimo.sh, un solo archivo con todo incrustado
lib/
  ORDER              orden de carga de los módulos (@payload = recursos incrustados)
  options.sh         tablas de opciones, rutas y valores por defecto
  core.sh            utilidades: msg, say, warn, kw (kwriteconfig6)…
  i18n.sh            idioma y traducción al inglés (EN_ES ↔ EN_TO)
  env.sh             comprobaciones (no root, Plasma 6, qdbus) y control de plasmashell
  ui.sh  wizard.sh   asistente, pantallas de elección y resumen
  preview.sh         muestra de las tipografías en una ventana aparte
  resolve.sh         colores y textos derivados de las opciones elegidas
  tone.sh            tono del tema: tiñe los fondos del esquema con la paleta elegida
  state.sh           estado guardado, copia de seguridad, desinstalación
  render.sh          write_file: plantilla + sustitución de marcadores __ACC__, __C0__…
  apply/*.sh         un módulo por área: archivos, aspecto, animaciones, Konsole/Dolphin,
                     terminal (prompt y resumen), sonidos, botones, barras/menú/fondo,
                     entornos y apply_all
  restore.sh         restaurar copia y restablecer de fábrica
  flows.sh           flujos de instalar y reconfigurar, menú principal
  cli.sh             argumentos y punto de entrada
assets/
  MANIFEST           nombre del recurso → archivo (también fija el orden en el build)
  color-schemes/ konsole/ kxmlgui/ icons/ desktoptheme/ wallpaper/
  plasma-wallpaper/  fondo con reloj y monitor (QML)
  plasmoid-entornos/ widget de entornos (QML)
  aurorae/           decoración MinimoCirculos
  kwin-effects/      efectos de animación (JavaScript de KWin)
  scripts/           sounds.py (genera los sonidos) y fondo-vigia.sh
tests/run.sh         pruebas, sin KDE: HOME temporal y comandos simulados
```

## Desarrollo

```bash
make          # build + lint + pruebas
make build    # solo dist/minimo.sh
make lint     # shellcheck del código y de los scripts incluidos
make test     # tests/run.sh (ejecutar como usuario normal, no root)
```

Necesitas `shellcheck`; `jq` y `xmllint` son opcionales (validan JSON/SVG en las pruebas).
GitHub Actions ejecuta lo mismo en cada push (`.github/workflows/ci.yml`).

### Añadir o cambiar una plantilla

1. Crea o edita el archivo en `assets/`.
2. Si es nuevo, añade una línea `nombre<TAB>ruta` en `assets/MANIFEST`.
3. Úsalo desde el código con `write_file "$destino" nombre` (o `payload nombre`).
4. Si usa un marcador nuevo (`__ALGO__`), añádelo a `write_file` en `lib/render.sh`.
   `make test` falla si queda algún marcador sin reemplazar.

### Añadir una opción

1. Añade la tabla en `lib/options.sh` (formato `clave|Nombre|descripción`).
2. Crea el paso `step_…` en `lib/wizard.sh` y la línea del resumen en `summary_lines`.
3. Guarda y carga la clave en `save_state` / `load_state` (`lib/state.sh`).
4. Añade el argumento en `lib/cli.sh` y aplica el cambio en un módulo de `lib/apply/`.
5. Si el texto es nuevo, añade su traducción en `lib/i18n.sh` (misma posición en `EN_ES` y `EN_TO`).

### Reglas

- Nunca editar `dist/minimo.sh` a mano: se regenera.
- Todo lo que se escribe en el sistema va a `~/.config` o `~/.local/share`; nunca `sudo`.
- Lo que Minimo deja corriendo en segundo plano se lanza con `9>&-`, para que no herede el
  bloqueo de «una sola ejecución» (`make test` lo comprueba).
- Antes de cambiar un archivo del usuario, `backup_once` guarda una copia en
  `~/.config/minimo-backup`, y `--restaurar` debe poder deshacerlo.
