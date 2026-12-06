# M-I-N-I-M-O

**Tema minimalista para KDE Plasma 6.** Un asistente en la terminal configura en unos
minutos los colores, el fondo con reloj y monitor del sistema, las ventanas, el cursor, Dolphin,
Konsole, las barras, el menú, el buscador, las animaciones, la tipografía, la terminal y los sonidos.
Puedes deshacerlo en cualquier momento.

![Escritorio con Minimo en modo oscuro, tono azul y acento dorado](docs/escritorio-oscuro.jpg)

<p align="center">
  <img src="https://img.shields.io/badge/KDE_Plasma-6-1d99f3?logo=kde&logoColor=white" alt="KDE Plasma 6">
  <img src="https://img.shields.io/badge/Bash-5-4eaa25?logo=gnubash&logoColor=white" alt="Bash">
  <img src="https://img.shields.io/badge/sin_sudo-solo_tu_usuario-6c757d" alt="Sin sudo">
  <img src="https://img.shields.io/badge/idioma-español_·_English-d6a85c" alt="Español e inglés">
</p>

---

## Contenido

- [Características](#características)
- [Capturas](#capturas)
- [Compatibilidad](#compatibilidad)
- [Requisitos](#requisitos)
- [Instalación](#instalación)
- [Uso](#uso)
- [Configuración](#configuración)
- [Terminal](#terminal)
- [Deshacer los cambios](#deshacer-los-cambios)
- [Qué archivos toca](#qué-archivos-toca)
- [Problemas conocidos y soluciones](#problemas-conocidos-y-soluciones)
- [Desarrollo](#desarrollo)
- [Créditos](#créditos)

---

## Características

- **Modo claro u oscuro y 9 tonos:** neutro, gris, azul, verde, morado, ámbar, naranja, vino
  y cian. El tono tiñe ventanas, barras, barras de título y Konsole sin cambiar la luminosidad.
- **10 colores de acento.** Uno de ellos es **Automático**, que toma el color de tu fondo de pantalla.
- **Fondo con reloj y monitor del sistema:** día, fecha y hora en grande, y widgets de CPU
  (con su modelo), RAM, tarjeta gráfica (VRAM), disco, procesos que más consumen y tiempo encendido.
  En modo claro, el texto se adapta a fotos oscuras o claras.
- **Íconos Papirus** con las carpetas del color que elijas.
- **Botones de ventana:** los de KDE, círculos de color o íconos discretos en gris, sin círculos.
- **Cursor:** el Breeze de KDE o el que ya tienes.
- **Dolphin y Konsole minimalistas.**
- **Barras:** una barra flotante abajo, o barra superior con dock.
- **Ícono del menú de inicio:** logo de tu distribución, gato, terminal, hexágono, montaña,
  órbita, rombo o cuadrícula.
- **Menú de inicio y buscador (Alt+Espacio) compactos**, sin búsquedas web.
- **Animaciones propias** (Minimo o Minimo ágil), las de KDE o ninguna.
- **Tipografía:** [Jost](https://fonts.google.com/specimen/Jost) para el escritorio y
  [Mononoki](https://github.com/madmalik/mononoki) para la terminal. El asistente puede abrir una
  ventana con una muestra de cada una antes de elegir.
- **Terminal:** prompt minimalista y un resumen del sistema al abrir Konsole (ver [Terminal](#terminal)).
- **Sonidos del sistema** que genera Minimo (Cristal o Madera), o los de KDE (Ocean).
- **Entornos de escritorio:** Normal, Desarrollador, Juegos y Multimedia, cada uno con sus ventanas.
- **Reversible:** antes de cambiar nada, guarda una copia de tu configuración.
- **Sin `sudo`:** todo se guarda en tu carpeta personal.
- **Español o inglés**, según el idioma de tu sistema.

## Capturas

| Modo oscuro | Modo claro |
|---|---|
| ![Modo oscuro](docs/escritorio-oscuro.jpg) | ![Modo claro con fondo verde y monitor a la izquierda](docs/escritorio-claro.jpg) |
| **Menú de inicio** | **Buscador (Alt+Espacio)** |
| ![Menú de inicio minimalista](docs/menu-inicio.jpg) | ![Buscador centrado](docs/buscador.jpg) |

El asistente en la terminal:

| Menú principal | Tono del tema | Color de acento |
|---|---|---|
| ![Menú principal](docs/asistente-menu.png) | ![Elegir el tono](docs/asistente-tono.png) | ![Elegir el acento](docs/asistente-acento.png) |
| **Widgets del escritorio** | **Resumen antes de instalar** | **Reconfigurar** |
| ![Elegir widgets](docs/asistente-widgets.png) | ![Resumen](docs/asistente-resumen.png) | ![Reconfigurar](docs/reconfigurar.png) |

## Compatibilidad

Minimo necesita **KDE Plasma 6**. En Plasma 5 se detiene sin cambiar nada.

| Sistema | Plasma | Estado |
|---|---|---|
| Kubuntu 26.04 (Wayland) | 6.6 | ✅ Probado, en uso diario |
| Kubuntu 26.04 (X11) | 6.6.7 | ✅ Probado de principio a fin: instalar, reconfigurar, modo claro y restaurar |
| KDE neon, Fedora KDE, Arch / EndeavourOS / Manjaro, openSUSE Tumbleweed, Debian 13 | 6.x | 🟡 Usa solo las herramientas estándar de Plasma 6, así que debería funcionar, pero no se ha probado |
| Kubuntu 24.04 LTS y otros con Plasma 5 | 5.x | ❌ No es compatible |

- **Wayland y X11:** funciona en los dos.
- **Otros escritorios** (GNOME, XFCE…) **no son compatibles.** Ejecuta Minimo desde tu sesión
  de Plasma, no por SSH.
- **Tarjeta gráfica:** el widget de VRAM reconoce NVIDIA (con `nvidia-smi`), AMD e Intel. Si la
  gráfica dedicada está en reposo, muestra «reposo» y no la despierta.

## Requisitos

**Obligatorios.** Casi siempre vienen con Plasma 6:

| Herramienta | Kubuntu / Debian | Fedora | Arch |
|---|---|---|---|
| `kwriteconfig6`, `kreadconfig6` | `libkf6config-bin` | `kf6-kconfig` | `kconfig` |
| `qdbus6` | `qdbus-qt6` o `qt6-tools-dev-tools` | `qt6-qttools` | `qt6-tools` |

**Opcionales:**

| Para qué | Paquete |
|---|---|
| Botones de ventana en círculo | El motor de decoraciones Aurorae: `kwin-style-aurorae` en Kubuntu, `aurorae` en Arch y Fedora. Si falta, Minimo te avisa y deja los botones de KDE. |
| Íconos Papirus y color de carpetas | `papirus-icon-theme`. Si no lo tienes, Minimo lo descarga en tu carpeta personal (necesita unos 800 MB libres). |
| Descargar Jost, Mononoki, los íconos Papirus y fastfetch | `curl` o `wget` |
| Descomprimir Mononoki | `unzip` o, si no está, `python3` |
| Generar los sonidos Cristal y Madera | `python3` |
| Fondo en PNG | `rsvg-convert` o ImageMagick |
| Resumen del sistema al abrir Konsole | `fastfetch`. Si no lo tienes, Minimo descarga la versión oficial en `~/.local/share/minimo/bin`, sin contraseña. |

En Kubuntu, puedes instalar todo lo opcional con:

```bash
sudo apt install kwin-style-aurorae papirus-icon-theme curl unzip python3 librsvg2-bin fastfetch
```

## Instalación

```bash
git clone https://github.com/TU_USUARIO/M-I-N-I-M-O.git
cd M-I-N-I-M-O
bash minimo.sh
```

> Ejecútalo **con tu usuario, sin `sudo`**. Minimo se niega a ejecutarse como root.

**Un solo archivo para otro equipo:** `./build.sh` (o `make build`) genera `dist/minimo.sh`,
un archivo que lo incluye todo. Cópialo a otro equipo y ejecútalo con `bash minimo.sh`.

## Uso

```bash
bash minimo.sh                  # menú principal
bash minimo.sh --reconfigurar   # cambiar solo algunas opciones
bash minimo.sh --restaurar      # volver a tu configuración de antes de Minimo
bash minimo.sh --fabrica        # restablecer KDE Plasma como recién instalado
bash minimo.sh --instalar       # ir directo al asistente de instalación
bash minimo.sh --help           # todas las opciones sin menú (--acento, --fondo, --si…)
```

Si usas el archivo único, cambia `minimo.sh` por `dist/minimo.sh` (por ejemplo, `bash dist/minimo.sh --reconfigurar`).

El menú principal tiene cuatro acciones:

1. **Instalar Minimo:** un asistente de 17 pasos. Escribe el número de la opción y pulsa Enter.
   Si pulsas Enter sin escribir nada, se elige la opción recomendada, y `0` vuelve al paso anterior
   sin perder lo que elegiste. Al final aparece un resumen y la pregunta `¿Instalar ahora? [S/n]`
   (con `0` vuelves a los pasos para cambiar algo).
2. **Reconfigurar:** muestra tus 17 opciones actuales numeradas. Cambia solo las que quieras y
   pulsa **A** para aplicar.
3. **Volver a como estaba:** recupera la copia de tu configuración anterior.
4. **Restablecer de fábrica:** deja Plasma como recién instalado. Tienes que escribir `RESTABLECER`.

Los cambios se aplican al momento. Si algo no se actualiza, **cierra sesión y vuelve a entrar.**

## Configuración

### Los pasos del asistente

| # | Paso | Opción | Valores (**en negrita**, el predeterminado) |
|---|---|---|---|
| 1 | Modo | `--modo` | **`oscuro`**, `claro` |
| 1b | Tono del tema | `--tono` | **`neutro`**, `gris`, `azul`, `verde`, `morado`, `amarillo` (ámbar), `naranja`, `rojo` (vino), `cian` |
| 2 | Color de acento | `--acento` | `auto`, **`dorado`**, `amarillo`, `naranja`, `rojo`, `verde`, `cian`, `azul`, `morado`, `gris` |
| 3 | Fondo de pantalla | `--fondo` | `actual` (mantener el tuyo), **`acento`**, `pizarra`, `gris`, `azul`, `verde`, `morado`, `amarillo` (ámbar), `naranja`, `rojo` (vino), `cian` |
| 4 | Color de las carpetas | `--carpetas` | `actual`, **`acento`**, `azul`, `rojo`, `verde`, `amarillo`, `naranja`, `morado`, `cian`, `grisazul`, `gris` |
| 5 | Botones de ventana | `--botones` | **`breeze`** (los de KDE), `color` (círculos de color), `discreto` (íconos grises, sin círculos) |
| 6 | Cursor | `--cursor` | **`breeze`** (el de KDE), `actual` (mantener el tuyo) |
| 7 | Dolphin | `--dolphin` | **`minimal`** (barra superior simple, con título), `kde` |
| 8 | Barras | `--barras` | **`una`** (barra flotante abajo), `dos` (barra superior y dock) |
| 9 | Entornos de escritorio | `--entornos` | **`no`**, `si` |
| 10 | Ícono del menú | `--icono` | `distro`, `gato`, `terminal`, `hexagono`, **`montana`**, `orbita`, `rombo`, `cuadricula` |
| 10b | Color del gato | `--gato` | **`auto`**, `blanco`, `negro` |
| 11 | Menú de inicio | `--menu` | **`minimal`**, `kde` |
| 12 | Buscador | `--buscador` | **`minimal`**, `kde` |
| 13 | Animaciones | `--animaciones` | **`minimo`**, `minimo_agil`, `kde`, `ninguna` |
| 14 | Widgets del escritorio | `--widgets` | Lista separada por comas: `reloj`, `cpu`, `ram`, `gpu`, `disco`, `procesos`, `encendido`, o `ninguno` (**`reloj`**) |
| 14b | Lado del monitor | `--lado` | **`izquierda`**, `derecha` |
| 14c | Orden del monitor | `--orden` | **`predeterminado`** (CPU, RAM, gráfica, disco, encendido, procesos) o tu lista, por ejemplo `ram,cpu,disco` |
| 15 | Tipografía del escritorio | `--tipografia` | **`minimo`** (Jost), `actual` |
| 16 | Tipografía de la terminal | `--tipografia-terminal` | **`mononoki`**, `actual` |
| 16b | Prompt de la terminal | `--prompt` | **`minimo`**, `actual` |
| 16c | Resumen al abrir Konsole | `--resumen` | **`si`**, `no` |
| 17 | Sonidos | `--sonidos` | **`cristal`**, `madera`, `kde` (Ocean) |

Los pasos 1b, 10b, 14b y 14c aparecen dentro de su paso principal: el color del gato solo si
eliges el gato, y el lado y el orden solo si eliges algún widget del monitor. En los pasos 15 y 16
puedes elegir «Ver cómo se ven» para abrir una muestra de las tipografías. En el paso 17, escribe
`e` y el número (por ejemplo, `e1`) para escuchar una muestra antes de elegir.

### Sin menú (para scripts o para repetir una configuración)

Las opciones que no indiques se preguntan en el asistente. Con `--si`, Minimo no pide
confirmación y usa los valores predeterminados para el resto.

```bash
# Oscuro, tono azul, acento dorado, dos barras y monitor completo a la derecha
bash minimo.sh --modo oscuro --tono azul --acento dorado --fondo azul --carpetas acento \
  --botones color --barras dos --icono gato --gato auto \
  --widgets reloj,cpu,ram,gpu,disco,procesos,encendido --lado derecha \
  --entornos no --sonidos cristal --si

# Claro y sobrio, con una sola barra
bash minimo.sh --modo claro --acento azul --fondo verde --botones discreto \
  --barras una --icono montana --widgets reloj,cpu,ram,disco --si

# Cambiar solo el acento de una instalación existente
bash minimo.sh --reconfigurar --acento verde --si
```

### Idioma

Minimo usa el idioma de Plasma: español si es `es` y, si no, inglés.
Para elegirlo tú: `MINIMO_LANG=en bash minimo.sh`.

### Dónde se guarda tu elección

Minimo guarda tus opciones en `~/.config/minimo/minimo.conf` y las usa como punto de partida
la próxima vez que lo abras.

## Terminal

El paso 16 del asistente configura la terminal en tres pantallas: tipografía, prompt y resumen.

- **Prompt de Minimo:** muestra tu usuario (en tu color de acento), la máquina y la carpeta en una
  línea, y escribes en la de abajo. El signo se pone rojo si el último comando falló, y si tienes un
  entorno virtual de Python activo, su nombre aparece delante. Es **Bash puro**, sin Oh My Bash ni
  otras dependencias. Si cambias el acento (o usas el automático), el prompt lo sigue.
- **Resumen al abrir Konsole:** logo, sistema, hardware y los colores de tu tema, al estilo de
  fastfetch. Solo aparece al abrir una ventana o pestaña de Konsole, no en el panel de terminal de
  Dolphin ni en subshells. Usa su propia configuración (`~/.local/share/minimo/fastfetch.jsonc`) y no
  toca la tuya de `~/.config/fastfetch`. Si tu tipografía de Konsole es una Nerd Font, muestra íconos.
- **Tipografía Mononoki:** monoespaciada y redondeada, pensada para programar. Si junto a
  `minimo.sh` hay un `Mononoki.zip` (el oficial o la Nerd Font), Minimo lo usa; si no, descarga la
  versión oficial. Se instala en `~/.local/share/fonts/Minimo/`, junto a Jost.

Todo vive en `~/.local/share/minimo/terminal.sh`. En tu `~/.bashrc` solo se agrega, al final, un
bloque marcado que lo carga:

```bash
# >>> minimo: terminal >>>
[ -f "$HOME/.local/share/minimo/terminal.sh" ] && . "$HOME/.local/share/minimo/terminal.sh"
# <<< minimo: terminal <<<
```

Antes de agregarlo, Minimo guarda una copia de tu `~/.bashrc` en `~/.config/minimo-backup/bashrc`.
El bloque se quita al elegir «Mantener el actual» en el prompt y «No mostrar» en el resumen
(en **Reconfigurar**, opción 16), o al deshacer Minimo con `--restaurar` o `--fabrica`.

## Deshacer los cambios

| Quiero… | Comando | Qué hace |
|---|---|---|
| Volver a mi escritorio de antes | `bash minimo.sh --restaurar` | Recupera la copia guardada en `~/.config/minimo-backup` y quita todo lo de Minimo. |
| Dejar Plasma como recién instalado | `bash minimo.sh --fabrica` | Mueve tu configuración de KDE (apariencia, paneles, atajos, efectos, Dolphin, Konsole…) a una carpeta de respaldo. **No borra nada.** Conserva tus archivos, el idioma, el teclado, las pantallas, KWallet, el Wi-Fi y tus programas. |

Después de restaurar, **cierra sesión y vuelve a entrar** para ver el cambio completo.

## Qué archivos toca

Todo queda dentro de tu carpeta personal. Minimo nunca escribe en `/usr` ni usa `sudo`.

- **Configuración de KDE** en `~/.config/`: `kdeglobals`, `kwinrc`, `plasmashellrc`,
  `plasma-org.kde.plasma.desktop-appletsrc`, `konsolerc`, `dolphinrc`, `krunnerrc`, `kcminputrc`,
  entre otros. Antes de cambiarlos, guarda una copia en `~/.config/minimo-backup/`.
- **Tus opciones** en `~/.config/minimo/minimo.conf`.
- **`~/.bashrc`:** un bloque marcado al final que carga la terminal de Minimo (ver [Terminal](#terminal)).
- **Temas y recursos** en `~/.local/share/`:
  - `color-schemes/` (`Minimo.colors` y `MinimoClaro.colors`)
  - `konsole/` (`Minimo.profile` y `Minimo.colorscheme`)
  - `kxmlgui5/` (barras de herramientas de Dolphin y Konsole)
  - `aurorae/themes/MinimoCirculos`
  - `kwin/effects/minimo_*`
  - `plasma/desktoptheme/minimo`
  - `plasma/wallpapers/org.minimo.fondo`
  - `plasma/plasmoids/org.minimo.*` (reloj, monitor y entornos)
  - `fonts/Minimo/` (Jost y Mononoki)
  - `sounds/minimo-*`
  - `icons/` (Papirus, si lo descarga, y los íconos del menú y de los entornos)
  - `wallpapers/Minimo/`
  - `minimo/`: `terminal.sh`, la configuración del resumen (`fastfetch.plantilla` y
    `fastfetch.jsonc`), `bin/fastfetch` si lo descargó, y los scripts `fondo-vigia.sh` y
    `ajuste-inicial.sh`
- **`~/.local/bin/papirus-folders`**, solo si Minimo tuvo que descargarlo para cambiar el color
  de las carpetas.
- **Inicio automático** en `~/.config/autostart/`:
  - `minimo-dolphin.desktop` deja Dolphin cargado para que abra al instante.
  - `minimo-ajuste-inicial.desktop` se ejecuta una sola vez y después se borra.
- **Servicio de usuario** en `~/.config/systemd/user/`: `minimo-fondo.path` y
  `minimo-fondo.service` conservan el reloj y los widgets si cambias el fondo con «Establecer como
  fondo». No usa `sudo`.

El fondo generado está en `~/.local/share/wallpapers/Minimo/`. Es una carpeta oculta: en Dolphin,
pulsa Ctrl+H para verla. Solo existe si eliges un fondo de Minimo y no «Mantener mi fondo actual».

## Problemas conocidos y soluciones

| Síntoma | Qué hacer |
|---|---|
| «No encuentro Plasma en ejecución» | Ejecuta Minimo desde una terminal dentro de tu sesión de Plasma, no por SSH ni desde otro escritorio. |
| «Tu Plasma no tiene el motor de decorados Aurorae» | Instala `kwin-style-aurorae` (o `aurorae`) y vuelve a elegir **Reconfigurar**. |
| «Minimo ya se está ejecutando en otra ventana» | Cierra la otra terminal donde está abierto. Si no hay ninguna, cierra sesión y vuelve a entrar. |
| Al reconfigurar sale «Dolphin está abierto» aunque no tengas ninguna ventana de Dolphin | Lo provoca el Dolphin que Minimo deja cargado en segundo plano. Puedes ignorar el aviso: el diseño se aplica al volver a entrar en la sesión. *(Pendiente de corregir.)* |
| Los entornos Desarrollador, Juegos y Multimedia muestran el fondo normal de Plasma | Entra una vez en cada entorno y vuelve a elegir **Reconfigurar**. *(Pendiente de corregir.)* |
| Konsole o Dolphin no cambian de aspecto | Ciérralos del todo, o cierra sesión y vuelve a entrar: al cerrarse guardan su disposición anterior. |
| Una opción da «Valor no válido» | Comprueba cómo se escribe en la tabla de [Configuración](#configuración). Por ejemplo, es `discreto` y no `discretos`. |
| El asistente se ve cortado | Agranda la terminal a 100 columnas o más. |

## Desarrollo

```
minimo.sh            punto de entrada en modo desarrollo (carga lib/ y assets/)
build.sh             genera dist/minimo.sh, un solo archivo que lo incluye todo
lib/                 módulos en Bash: opciones, asistente, aplicar, restaurar, CLI…
  apply/*.sh         un módulo por área: aspecto, animaciones, Konsole/Dolphin, barras, sonidos…
assets/              plantillas: esquemas de color, Konsole, Aurorae, efectos de KWin,
                     fondo con reloj y monitor (QML), widget de entornos, íconos, sonidos
tests/run.sh         pruebas sin KDE (HOME temporal y comandos simulados)
```

```bash
make          # compilar, revisar y probar
make build    # solo dist/minimo.sh
make lint     # shellcheck
make test     # tests/run.sh (con tu usuario, no como root)
```

Necesitas `shellcheck`; `jq` y `xmllint` son opcionales (validan JSON y SVG en las pruebas).
GitHub Actions ejecuta lo mismo en cada push (`.github/workflows/ci.yml`).

**Reglas del proyecto:**

- No edites `dist/minimo.sh` a mano: se vuelve a generar.
- Todo se escribe en `~/.config` o `~/.local/share`, nunca con `sudo`.
- Antes de cambiar un archivo del usuario, `backup_once` guarda una copia, y `--restaurar` debe
  poder deshacer el cambio.
- Lo que Minimo deja corriendo en segundo plano se lanza con `9>&-`, para que no herede el
  bloqueo de «una sola ejecución».

**Para añadir o cambiar una plantilla:**

1. Crea o edita el archivo en `assets/`.
2. Si es nuevo, añade una línea `nombre<TAB>ruta` en `assets/MANIFEST`.
3. Úsalo desde el código con `write_file "$destino" nombre` (o `payload nombre`).
4. Si usa un marcador nuevo (`__ALGO__`), añádelo a `write_file` en `lib/render.sh`.
   `make test` falla si queda algún marcador sin reemplazar.

**Para añadir una opción:**

1. Añade su tabla en `lib/options.sh` (formato `clave|Nombre|descripción`).
2. Crea el paso `step_…` en `lib/wizard.sh`, añádelo a `STEPS` y al menú de Reconfigurar en
   `lib/flows.sh`, y añade su línea del resumen en `summary_lines`.
3. Guarda y carga el valor en `save_state` / `load_state` (`lib/state.sh`).
4. Añade el argumento en `lib/cli.sh`.
5. Aplica el cambio en un módulo de `lib/apply/`.
6. Añade la traducción en `lib/i18n.sh` (en la misma posición en `EN_ES` y `EN_TO`).

Los cambios de cada versión están en [CHANGELOG.md](CHANGELOG.md).

## Créditos

- [KDE Plasma](https://kde.org/plasma-desktop/), sobre el que se construye todo.
- [Papirus Icon Theme](https://github.com/PapirusDevelopmentTeam/papirus-icon-theme) y
  [papirus-folders](https://github.com/PapirusDevelopmentTeam/papirus-folders).
- Las fuentes [Jost](https://fonts.google.com/specimen/Jost) y
  [Mononoki](https://github.com/madmalik/mononoki), bajo la licencia SIL Open Font License.
- [fastfetch](https://github.com/fastfetch-cli/fastfetch), para el resumen del sistema en Konsole.
