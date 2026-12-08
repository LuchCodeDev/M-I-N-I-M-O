# M-I-N-I-M-O

**Tema minimalista para KDE Plasma 6.** Un asistente en la terminal configura en unos
minutos los colores, el fondo con reloj y monitor del sistema, el tema del escritorio, los íconos,
las ventanas y sus bordes, el cursor, Dolphin, Konsole, las barras, el menú, el buscador, las
animaciones, la tipografía, la terminal y los sonidos. Puedes deshacerlo en cualquier momento.

![Escritorio con Minimo en modo oscuro, tono azul y acento dorado](docs/escritorio-oscuro.jpg)

<p align="center">
  <img src="https://img.shields.io/badge/KDE_Plasma-6-1d99f3?logo=kde&logoColor=white" alt="KDE Plasma 6">
  <img src="https://img.shields.io/badge/Bash-5-4eaa25?logo=gnubash&logoColor=white" alt="Bash">
  <img src="https://img.shields.io/badge/sin_sudo-solo_tu_usuario-6c757d" alt="Sin sudo (salvo el efecto opcional de los bordes, si aceptas)">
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
- **Tu foto de fondo, sin perder el reloj:** si cambias el fondo con el tipo «Imagen» o con
  «Establecer como fondo» (Dolphin, Gwenview…), Minimo pone esa misma imagen en su fondo y el reloj y
  los widgets siguen ahí. Con entornos de escritorio, el fondo se sincroniza: si lo cambias en uno,
  los demás toman la misma imagen, pantalla por pantalla (cada monitor conserva el suyo), y cada
  entorno nuevo empieza con ese fondo. No queda nada corriendo: un servicio de usuario de systemd se
  activa solo cuando Plasma guarda la configuración del escritorio.
- **Íconos a elegir:** Papirus (el de siempre), [Colloid](https://github.com/vinceliuice/Colloid-icon-theme),
  [Tela Circle](https://github.com/vinceliuice/Tela-circle-icon-theme) o [Kora](https://github.com/bikass/kora),
  con las carpetas del color de acento, de un color de la lista o con su color original. La
  variante clara u oscura sigue al modo.
- **Tema del escritorio:** el de Minimo (Breeze), [Orchis](https://github.com/vinceliuice/Orchis-kde),
  [Graphite](https://github.com/vinceliuice/Graphite-kde-theme) o
  [Gently Color](https://github.com/L4ki/Gently-Color-Plasma-Themes). De cada tema se toman solo la
  barra, los menús y la decoración de las ventanas; los colores siguen siendo los de Minimo (modo,
  tono y acento), y al cambiar entre claro y oscuro cambia también la variante del tema. Los temas
  que traen colores fijos (Orchis, sobre todo) se recolorean cada vez que instalas o reconfiguras,
  siempre a partir de la copia original: la barra, los menús, los globos de ayuda y la barra de
  título toman el tono, y los detalles de acento, tu acento (también el Automático).
- **Botones de ventana:** los de KDE (o los del tema), círculos de color o íconos discretos en gris, sin círculos.
- **Bordes de color en las ventanas:** una línea fina, sin brillo, según el tema, del color de
  acento o del color que elijas (también `#RRGGBB`). Funciona con cualquier tema. También en
  **arcoíris** (colores suaves que rodean la ventana, quietos o girando) y con un **parpadeo suave**,
  solo en la ventana activa; para eso Minimo compila su propia versión del efecto, si aceptas.
- **Cursor:** el Breeze de KDE o el que ya tienes.
- **Dolphin y Konsole minimalistas.**
- **Barras:** una barra flotante abajo, o barra superior con dock.
- **Ícono del menú de inicio:** el logo de tu distribución, un gato (blanco o negro) o una de 21
  imágenes: logotipos de Arch, Debian, Fedora, Linux (Tux), Mandriva, Mint, openSUSE, Red Hat,
  Ubuntu, Windows y Zorin, en silueta (blanca o negra) o a color.
- **Menú de inicio y buscador (Alt+Espacio) compactos**, sin búsquedas web.
- **Animaciones propias** (Minimo o Minimo ágil), las de KDE o ninguna.
- **Tipografía:** [Jost](https://fonts.google.com/specimen/Jost) para el escritorio y
  [Mononoki](https://github.com/madmalik/mononoki) para la terminal. El asistente puede abrir una
  ventana con una muestra de cada una antes de elegir.
- **Terminal:** prompt minimalista y un resumen del sistema al abrir Konsole (ver [Terminal](#terminal)).
- **Sonidos del sistema** que genera Minimo (Cristal o Madera), o los de KDE (Ocean).
- **Entornos de escritorio:** Normal, Desarrollador, Juegos y Multimedia, cada uno con sus ventanas
  y el mismo fondo.
- **Reversible:** antes de cambiar nada, guarda una copia de tu configuración.
- **Sin `sudo`:** todo se guarda en tu carpeta personal. La única excepción es opcional: instalar
  el efecto de KWin que dibuja los bordes (o compilar su versión animada), y solo si respondes `s`
  (ver [Bordes](#configuración)).
- **Español o inglés**, según el idioma de tu sistema.

*Próximamente: temas de cursor.*

## Capturas

### Escritorio

| Modo oscuro | Modo claro |
|---|---|
| ![Modo oscuro](docs/escritorio-oscuro.jpg) | ![Modo claro con fondo verde y monitor a la izquierda](docs/escritorio-claro.jpg) |
| **Menú de inicio** | **Buscador (Alt+Espacio)** |
| ![Menú de inicio minimalista](docs/menu-inicio.jpg) | ![Buscador centrado](docs/buscador.jpg) |

### Temas del escritorio

![Vista previa de los temas Minimo, Orchis, Graphite y Gently Color en modo claro y oscuro, y en los tonos vino, azul y verde](docs/temas.png)

*Vista previa, no una captura:* está generada con los archivos reales de cada tema, ya recoloreados
por Minimo con el tono neutro y el acento dorado (los predeterminados): barra de título, menú y
barra de tareas. A la derecha, el modo oscuro con los tonos vino, azul y verde. El contenido de las
ventanas es solo de muestra, y en el escritorio real los menús y la barra pueden verse translúcidos.

### Íconos y carpetas

![Vista previa de los íconos Papirus, Colloid, Tela Circle y Kora, y de sus carpetas en cada color](docs/iconos.png)

*Vista previa:* los íconos son los SVG reales de cada pack, instalados por Minimo en una carpeta de
prueba (variante oscura, acento dorado). «Acento» es el color de las carpetas con «Del color de
acento»; «Original», el que trae el pack. En Papirus, el acento dorado usa la carpeta
`paleorange` de papirus-folders.

### Bordes de ventana

![Ilustración de los bordes de ventana: sin bordes, según el tema en modo oscuro y claro, del color de acento y personalizado](docs/bordes.png)

*Ilustración, no una captura:* el efecto de KWin no se puede mostrar fuera de Plasma, así que está
dibujada con la barra de título real de Minimo y una línea con los mismos valores que Minimo escribe
en `kwinrc` (1,5 px en la ventana activa; 1 px y más suave en las demás; esquinas de radio 10) y el
color exacto que calcula para cada opción.

### El asistente en la terminal

Estas capturas son de una versión anterior del asistente; abajo, en [Uso](#uso), tienes el texto
de las pantallas actuales.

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
| Botones de ventana en círculo y decoración de los temas | El motor de decoraciones Aurorae: `kwin-style-aurorae` en Kubuntu, `aurorae` en Arch y Fedora. Si falta, Minimo te avisa y deja los botones de KDE. |
| Bordes de color en las ventanas | El efecto de KWin [Rounded Corners](https://github.com/matinlotfali/KDE-Rounded-Corners) (ver abajo). Si falta, Minimo te ofrece instalarlo o te dice qué comando usar, y guarda tu elección. |
| Descargar Orchis, Graphite o Gently Color | `curl` o `wget` (y `sha256sum`, de coreutils, para comprobar cada descarga). Gently Color baja unos 31 MB. |
| Que Orchis, Graphite y Gently Color tomen el modo, el tono y el acento (recolorear) | `python3`. Si no está, el tema se instala igual pero conserva algunos de sus colores. |
| Íconos Papirus y color de carpetas | `papirus-icon-theme`. Si no lo tienes, Minimo lo descarga en tu carpeta personal (necesita unos 800 MB libres). |
| Descargar Jost, Mononoki, los íconos (Papirus, Colloid, Tela Circle o Kora) y fastfetch | `curl` o `wget` |
| Cambiar el color de las carpetas de Kora | `python3`. Si no está, Kora queda con sus carpetas azules. |
| Descomprimir Mononoki | `unzip` o, si no está, `python3` |
| Generar los sonidos Cristal y Madera | `python3` |
| Fondo en PNG | `rsvg-convert` o ImageMagick |
| Resumen del sistema al abrir Konsole | `fastfetch`. Si no lo tienes, Minimo descarga la versión oficial en `~/.local/share/minimo/bin`, sin contraseña. |

En Kubuntu, puedes instalar todo lo opcional con:

```bash
sudo apt install kwin-style-aurorae papirus-icon-theme curl unzip python3 librsvg2-bin fastfetch
```

**El efecto Rounded Corners (opcional, para los bordes).** Son los mismos comandos que Minimo te
muestra, y que ejecuta solo si respondes `s` en el paso de bordes. Después de instalarlo, cierra
sesión y vuelve a entrar.

Kubuntu y Ubuntu, con el PPA del autor (si no tienes `add-apt-repository`, instala antes
`software-properties-common`). En X11, el paquete es `kwin-effect-roundcorners-x11`:

```bash
sudo add-apt-repository -y ppa:matinlotfali/kde-rounded-corners
```

```bash
sudo apt update && sudo apt install -y kwin-effect-roundcorners
```

KDE neon usa el mismo PPA, con los paquetes `kwin-effect-roundcorners-neon` o
`kwin-effect-roundcorners-x11-neon`.

Fedora, con el repositorio Copr del autor (en X11, `kwin-effect-roundcorners-x11`):

```bash
sudo dnf copr enable -y matinlotfali/KDE-Rounded-Corners
```

```bash
sudo dnf install -y kwin-effect-roundcorners
```

Arch y derivadas, desde AUR con `paru` o `yay` (en X11, `kwin-effect-rounded-corners-x11-git`):

```bash
paru -S --needed kwin-effect-rounded-corners-git
```

En otras distribuciones, sigue las instrucciones del
[repositorio del efecto](https://github.com/matinlotfali/KDE-Rounded-Corners).

**Bordes en arcoíris o con parpadeo (opcional).** Los paquetes de arriba no saben animar el borde:
para eso Minimo compila una versión modificada de KDE-Rounded-Corners (el código del autor en un
commit fijo, más el parche [`assets/rounded-corners/minimo-animado.patch`](assets/rounded-corners/minimo-animado.patch)).
Te muestra los comandos y pregunta `¿Continuar? Te pedirá tu contraseña. [s/N]`; solo con `s` los
ejecuta, y `sudo` te pide la contraseña en la terminal. Si tenías el paquete del PPA, Copr o AUR,
primero lo quita (las dos versiones no pueden convivir). Necesita estas herramientas, que instala
en el mismo paso:

| Distribución | Paquetes para compilar |
|---|---|
| Kubuntu, Ubuntu y KDE neon | `git cmake g++ make extra-cmake-modules kwin-dev qt6-base-private-dev qt6-base-dev-tools libkf6kcmutils-dev libdrm-dev gettext`; en X11, también `kwin-x11-dev` |
| Fedora | `git cmake gcc-c++ make extra-cmake-modules kwin-devel kf6-kconfigwidgets-devel libepoxy-devel kf6-kcmutils-devel kf6-ki18n-devel qt6-qtbase-private-devel wayland-devel libdrm-devel`; en X11, también `kwin-x11-devel` |
| Arch y derivadas | `git cmake extra-cmake-modules base-devel vulkan-headers`; en X11, también `kwin-x11` |

Por ejemplo, en Kubuntu con Wayland y el paquete del PPA instalado, Minimo ejecuta:

```bash
sudo apt remove -y kwin-effect-roundcorners
sudo apt install -y git cmake g++ make extra-cmake-modules kwin-dev qt6-base-private-dev qt6-base-dev-tools libkf6kcmutils-dev libdrm-dev gettext
git clone -q https://github.com/matinlotfali/KDE-Rounded-Corners.git ~/.cache/minimo/efecto-bordes/src
git -C ~/.cache/minimo/efecto-bordes/src checkout -q -f ad2247d8aff70db42d6485ffa767172db565bec1
git -C ~/.cache/minimo/efecto-bordes/src clean -q -f -d -x
git -C ~/.cache/minimo/efecto-bordes/src apply ~/.cache/minimo/efecto-bordes/minimo-animado.patch
cmake -S ~/.cache/minimo/efecto-bordes/src -B ~/.cache/minimo/efecto-bordes/src/build -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_BUILD_TYPE=Release
cmake --build ~/.cache/minimo/efecto-bordes/src/build -j
sudo cmake --install ~/.cache/minimo/efecto-bordes/src/build
```

En X11, la compilación añade `-DKWIN_X11=ON`. Solo la instalación final usa `sudo`; el código y la
compilación quedan en `~/.cache/minimo/efecto-bordes/`. En otras distribuciones, Minimo no compila:
te enlaza las instrucciones del autor. En Fedora el paquete anterior se quita con `sudo rpm -e`, y en
Arch con `sudo pacman -R` (sin `-c` ni `-s`): los dos quitan exactamente ese paquete, o nada si otro lo
necesita.

Antes de cada paso con `sudo`, Minimo comprueba que no rompa nada:

- **`apt remove` y `apt install`:** primero los simula (`apt-get -s`, sin contraseña). Si quitarían
  cualquier otro paquete, no se ejecutan y Minimo te dice cuál.
- **`cmake --install`:** primero instala en una carpeta de prueba de tu usuario, sin `sudo`, y revisa
  la lista. Si algún archivo cae fuera de `/usr` o ya pertenece a otro paquete (`dpkg -S`,
  `rpm -qf` o `pacman -Qo`), no instala nada.
- Si algo no cuadra o un paso falla, la instalación de Minimo sigue y el borde se ve fijo.

**Después de actualizar Plasma** hay que volver a compilar el efecto. KWin solo carga efectos
compilados para su versión exacta: antes de abrir el plugin compara la versión que lleva grabada
(`org.kde.kwin.EffectPluginFactory` + la versión de KWin) y, si no coincide, lo salta sin cargarlo.
Así que una actualización deja el borde sin animar, pero no hace fallar a KWin. Minimo anota la versión de KWin y, al iniciar sesión, te avisa con una
notificación si cambió. Entonces ejecuta:

```bash
bash minimo.sh --reconstruir-efecto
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
bash minimo.sh --reconstruir-efecto   # volver a compilar los bordes animados tras actualizar Plasma
bash minimo.sh --help           # todas las opciones sin menú (--acento, --fondo, --si…)
```

Si usas el archivo único, cambia `minimo.sh` por `dist/minimo.sh` (por ejemplo, `bash dist/minimo.sh --reconfigurar`).

El menú principal tiene cuatro acciones:

1. **Instalar Minimo:** un asistente de 19 pasos en cuatro secciones: **Apariencia** (1–5),
   **Ventanas** (6–9), **Escritorio** (10–16) y **Sistema** (17–19). Arriba de cada pantalla ves
   dónde estás (`Paso 5 de 19 · Apariencia`) y debajo del título, para qué sirve el paso. Escribe
   el número de la opción y pulsa Enter. La opción recomendada lleva la marca «recomendado» y es
   la que se elige si pulsas Enter sin escribir nada; `0` vuelve al paso anterior sin perder lo
   que elegiste. Al final aparece un resumen con las mismas secciones y la pregunta
   `¿Instalar ahora? [S/n]` (con `0` vuelves a los pasos para cambiar algo).
2. **Reconfigurar:** muestra tus 19 opciones con las mismas secciones y números, cada una con su
   valor actual (`Bordes de ventana ....... Color de acento`). Escribe un número para cambiarla:
   en esa pantalla, «◂ actual» señala lo que tienes ahora. Lo que cambias se marca con
   «• cambiado» y la línea **A** dice cuántos cambios vas a aplicar. **A** aplica y **0** sale;
   si tienes cambios sin aplicar, Minimo pregunta antes de salir.
3. **Volver a como estaba:** recupera la copia de tu configuración anterior.
4. **Restablecer de fábrica:** deja Plasma como recién instalado. Tienes que escribir `RESTABLECER`.

Así se ve un paso del asistente (texto real, sin los colores de la terminal):

```
      M   I   N   I   M   O
      tema minimalista para KDE Plasma 6
      ─────────────────────────────────
      Paso 4 de 19 · Apariencia

   Íconos y carpetas
   Primero el estilo de los íconos; después, el color de las carpetas

     1   Papirus               redondeados y coloridos; el de siempre de Minimo · recomendado
     2   Colloid               planos y suaves · se descarga una vez
     3   Tela Circle           aplicaciones en círculo, carpetas limpias · se descarga una vez
     4   Kora                  con degradados suaves, igual en claro y oscuro · se descarga una vez
     5   Mantener mis íconos   no se cambia ningún ícono ni carpeta

   Elige 1-5 (Enter = 1):
```

Y Reconfigurar, después de cambiar el tema (el acento, el fondo y las carpetas llevan además una
muestra del color):

```
   Reconfigurar  — elige qué quieres cambiar

   Apariencia
     1  Modo y tono ............. Oscuro
     2  Color de acento ......... Dorado
     3  Fondo de pantalla ....... Igual que el acento
     4  Íconos y carpetas ....... Papirus · carpetas del acento
     5  Tema del escritorio ..... Orchis  • cambiado

   Ventanas
     6  Botones de ventana ...... Los del tema
     7  Bordes de ventana ....... No, como KDE
     8  Cursor .................. Breeze
     9  Dolphin ................. Minimo

   Escritorio
    10  Barras .................. Una barra flotante
    11  Entornos de escritorio .. No
    12  Ícono del menú .......... Logo de tu distribución
    13  Menú de inicio .......... Minimo
    14  Buscador ................ Minimo
    15  Animaciones ............. Minimo
    16  Widgets ................. Reloj y fecha

   Sistema
    17  Tipografía .............. Minimo (Jost)
    18  Terminal ................ Mononoki · prompt Minimo · con resumen
    19  Sonidos ................. Cristal

     A   Aplicar       1 cambio
     0   Salir sin aplicar

   Escribe el número de lo que quieres cambiar (1-19), A o 0:
```

Los cambios se aplican al momento. Si algo no se actualiza, **cierra sesión y vuelve a entrar.**

## Configuración

### Los pasos del asistente

| # | Paso | Opción | Valores (**en negrita**, el predeterminado) |
|---|---|---|---|
| 1 | Modo | `--modo` | **`oscuro`**, `claro` |
| 1b | Tono del tema | `--tono` | **`neutro`**, `gris`, `azul`, `verde`, `morado`, `amarillo` (ámbar), `naranja`, `rojo` (vino), `cian` |
| 2 | Color de acento | `--acento` | `auto`, **`dorado`**, `amarillo`, `naranja`, `rojo`, `verde`, `cian`, `azul`, `morado`, `gris` |
| 3 | Fondo de pantalla | `--fondo` | `actual` (mantener el tuyo), **`acento`**, `pizarra`, `gris`, `azul`, `verde`, `morado`, `amarillo` (ámbar), `naranja`, `rojo` (vino), `cian` |
| 4 | Íconos y carpetas | `--iconos` | **`papirus`**, `colloid`, `tela` (Tela Circle), `kora`, `actual` (mantener tus íconos) |
| 4b | Color de las carpetas | `--carpetas` | **`acento`**, `original` (el del pack), `azul`, `rojo`, `verde`, `amarillo`, `naranja`, `morado`, `cian`, `grisazul`, `gris` (y `actual`, como antes: igual que `--iconos actual`) |
| 5 | Tema del escritorio | `--tema` | **`minimo`** (Breeze con las tareas redondeadas de Minimo), `orchis`, `graphite`, `gently` (Gently Color) |
| 6 | Botones de ventana | `--botones` | **`breeze`** (los de KDE, o los del tema si elegiste uno), `color` (círculos de color), `discreto` (íconos grises, sin círculos) |
| 7 | Bordes de ventana | `--bordes`, `--arcoiris`, `--parpadeo` | **`no`** (como KDE), `tema` (a juego con el modo y el tono), `acento`, un color del acento (`azul`, `verde`, `rojo`…), uno propio (`#5e81ac`) o `arcoiris`. Con arcoíris, su movimiento: **`estatico`**, `lento` (una vuelta cada 20 s), `medio` (8 s) o `rapido` (3 s). Con cualquier color, la animación: **`no`** (fijo) o `si` (parpadeo suave, cada 4 s) |
| 8 | Cursor | `--cursor` | **`breeze`** (el de KDE), `actual` (mantener el tuyo) |
| 9 | Dolphin | `--dolphin` | **`minimal`** (barra superior simple, con título), `kde` |
| 10 | Barras | `--barras` | **`una`** (barra flotante abajo), `dos` (barra superior y dock) |
| 11 | Entornos de escritorio | `--entornos` | **`no`**, `si` |
| 12 | Ícono del menú | `--icono` | **`distro`** (el logo de tu distribución), `gato` o una imagen: `arch`, `arch-color`, `debian`, `fedora`, `linux`, `linux-color`, `linux2`, `linux3`, `mandriva`, `mint`, `mint-colot`, `nube-linux`, `opensuce`, `opensuce-color`, `redhat`, `redhat-color`, `ubuntu`, `ubuntu-color`, `windows`, `windows-color`, `zorin`. Las de versiones anteriores (`terminal`, `hexagono`, `montana`, `orbita`, `rombo`, `cuadricula`) pasan a `distro` |
| 12b | Color del ícono (el gato y las siluetas) | `--color-icono` (o `--gato`, como antes) | **`automatico`** (o `auto`: blanco en modo oscuro, negro en modo claro), `blanco`, `negro` |
| 13 | Menú de inicio | `--menu` | **`minimal`**, `kde` |
| 14 | Buscador | `--buscador` | **`minimal`**, `kde` |
| 15 | Animaciones | `--animaciones` | **`minimo`**, `minimo_agil`, `kde`, `ninguna` |
| 16 | Widgets del escritorio | `--widgets` | Lista separada por comas: `reloj`, `cpu`, `ram`, `gpu`, `disco`, `procesos`, `encendido`, o `ninguno` (**`reloj`**) |
| 16b | Lado del monitor | `--lado` | **`izquierda`**, `derecha` |
| 16c | Orden del monitor | `--orden` | **`predeterminado`** (CPU, RAM, gráfica, disco, encendido, procesos) o tu lista, por ejemplo `ram,cpu,disco` |
| 17 | Tipografía del escritorio | `--tipografia` | **`minimo`** (Jost), `actual` |
| 18 | Tipografía de la terminal | `--tipografia-terminal` | **`mononoki`**, `actual` |
| 18b | Prompt de la terminal | `--prompt` | **`minimo`**, `actual` |
| 18c | Resumen al abrir Konsole | `--resumen` | **`si`**, `no` |
| 19 | Sonidos | `--sonidos` | **`cristal`**, `madera`, `kde` (Ocean) |

Los pasos 1b, 12b, 16b y 16c aparecen dentro de su paso principal: el color del gato solo si
eliges el gato, y el lado y el orden solo si eliges algún widget del monitor. En el paso 7,
«Elegir un color» abre la lista de colores y «Personalizado», donde escribes uno como `#5e81ac`.
En los pasos 17 y 18 puedes elegir «Ver cómo se ven» para abrir una muestra de las tipografías.
En el paso 19, escribe `e` y el número (por ejemplo, `e1`) para escuchar una muestra antes de elegir.

**Íconos y carpetas (paso 4).** Primero eliges el pack y después el color de sus carpetas. Colloid,
Tela Circle y Kora se descargan una sola vez a `~/.cache/minimo/iconos/` (unos 6, 4 y 6 MB) y se
instalan en `~/.local/share/icons` con nombres de Minimo (`MinimoColloid-Light`/`-Dark`,
`MinimoTela…-light`/`-dark`, `MinimoKora`), sin contraseña. Colloid y Tela Circle los instala su
propio `install.sh`, siempre en esa carpeta. Con «Del color de acento», sus carpetas siguen al acento
de KDE al momento (también el Automático); con un color de la lista, se pintan de ese color exacto.
Kora trae carpetas azules fijas: Minimo las recolorea desde la copia original, conservando sus
degradados y sombras, y vuelve a pintarlas cuando cambias el acento; Kora no tiene variante clara
u oscura. Si la descarga falla, se usa Papirus. Si ya tenías Minimo, tu elección de carpetas se
conserva y el pack queda en Papirus.

**Temas (paso 5).** Se descargan una sola vez a `~/.cache/minimo/temas/` (sin contraseña) y se
instalan en tu carpeta personal con nombres de Minimo. Si la descarga falla, Minimo te avisa y sigue
con su propio tema. No se instalan el esquema de colores, Kvantum, SDDM, la pantalla de inicio, los
iconos ni los fondos del tema: el aspecto general sigue siendo el de Minimo.

**Ícono del menú (paso 12).** El logo de tu distribución (recomendado) toma el que declara el
sistema. El gato y las 14 siluetas (Arch, Debian, Fedora, Linux, Linux 2, Linux 3, Mandriva, Mint,
Nube Linux, openSUSE, Red Hat, Ubuntu, Windows y Zorin) tienen además **Color del ícono**:
Automático (blanco en modo oscuro, negro en modo claro; el recomendado), Blanco o Negro. Con
Automático, al cambiar de modo en Reconfigurar el ícono cambia con él. Las de color se usan tal
cual y no preguntan el color. Las imágenes son PNG que Minimo lleva dentro (`assets/icons/menu/`
y, en blanco, `assets/icons/menu/blanco/`) y copia a `~/.local/share/icons/hicolor/256x256/apps/`;
Plasma las escala al tamaño de la barra. Si tenías un ícono que ya no está (terminal, hexágono, montaña,
órbita, rombo o cuadrícula), Minimo usa el logo de tu distribución.

**Bordes (paso 7).** Los dibuja el efecto de KWin *Rounded Corners*, que se instala aparte (ver
[Requisitos](#requisitos)): una línea de 1,5 px en la ventana activa y de 1 px, más suave, en las
demás; no se dibuja en ventanas maximizadas, en mosaico ni a pantalla completa. «Según el tema» usa
una línea apenas más clara que la ventana en modo oscuro, apenas más oscura en modo claro, o del
color del tono si elegiste uno; se recalcula cada vez que reconfiguras.

Si eliges bordes de color y el efecto no está instalado, Minimo te muestra los comandos exactos y
pregunta `¿Instalarlo ahora? Te pedirá tu contraseña de administrador. [s/N]` (Enter = no). Solo
con `s` los ejecuta con `sudo`, que te pide la contraseña en la terminal; Minimo nunca la lee ni
la guarda, y él mismo sigue sin ejecutarse como root. En Kubuntu y Ubuntu usa el PPA del autor
(`add-apt-repository`, instalando antes `software-properties-common` si falta); en KDE neon, los
paquetes `-neon`; en Fedora, el repositorio Copr; en X11, la versión `-x11`. En Arch y derivadas
usa `paru` o `yay` si los tienes (piden la contraseña ellos mismos); si no, solo te dice qué
paquete de AUR instalar, igual que en otras distribuciones o si no hay `sudo`. Si dices que no o
la instalación falla, tu elección queda guardada y la instalación sigue: los bordes aparecerán
cuando instales el efecto y vuelvas a aplicar. Tras instalarlo, el efecto se carga del todo al
cerrar sesión y volver a entrar. Sin menú (`--si`), Minimo nunca usa `sudo` a menos que añadas
`--instalar-efecto`. Al restaurar (`--restaurar` o `--fabrica`) el paquete no se desinstala;
Minimo te muestra el comando para quitarlo (por ejemplo, `sudo apt remove kwin-effect-roundcorners`).

**Arcoíris y parpadeo.** En la lista de colores, **5 Arcoíris** pinta el borde con colores suaves
que rodean la ventana; después eliges su movimiento: **Estático** (recomendado), **Lento**,
**Medio** o **Rápido**. Para cualquier color (no para «No, como KDE») sigue **Animación del borde**:
**Fijo** (recomendado) o **Parpadeo suave**, que se enciende y se apaga despacio cada 4 s. Solo la
ventana activa se anima; las demás quedan quietas. En Reconfigurar se ve así:
`Bordes de ventana ....... Arcoíris · lento · parpadeo suave` o `Color de acento · fijo`.

Estas animaciones necesitan la versión del efecto que compila Minimo (ver
[Requisitos](#requisitos)). Si no está, Minimo te muestra los comandos y pregunta antes de
compilar; si dices que no o la compilación falla, tu elección queda guardada, la instalación sigue y,
mientras tanto, el borde se ve fijo con el efecto normal (el arcoíris, del color de acento). Sin menú,
solo compila si añades `--instalar-efecto`; si no, te dice que ejecutes
`bash minimo.sh --reconstruir-efecto`. Si vuelves a un borde fijo, Minimo devuelve las claves de la
animación a «no» y quita el aviso de inicio de sesión.

### Sin menú (para scripts o para repetir una configuración)

Las opciones que no indiques se preguntan en el asistente. Con `--si`, Minimo no pide
confirmación y usa los valores predeterminados para el resto. Sin menú, Minimo nunca usa `sudo`;
para que instale el efecto de los bordes si falta, añade `--instalar-efecto` (`sudo` te pedirá la
contraseña en la terminal).

```bash
# Oscuro, tono azul, acento dorado, dos barras y monitor completo a la derecha
bash minimo.sh --modo oscuro --tono azul --acento dorado --fondo azul --carpetas acento \
  --botones color --barras dos --icono gato --color-icono automatico \
  --widgets reloj,cpu,ram,gpu,disco,procesos,encendido --lado derecha \
  --entornos no --sonidos cristal --si

# Tema Orchis con bordes del color de acento
bash minimo.sh --reconfigurar --tema orchis --bordes acento --si
# Íconos Tela Circle con carpetas verdes y bordes de un color propio
bash minimo.sh --reconfigurar --iconos tela --carpetas verde --bordes '#5e81ac' --si
# Lo mismo, instalando el efecto de los bordes si falta (sudo pedirá tu contraseña)
bash minimo.sh --reconfigurar --bordes acento --instalar-efecto --si
# Bordes en arcoíris que giran despacio y parpadean, compilando el efecto si falta
bash minimo.sh --reconfigurar --bordes arcoiris --arcoiris lento --parpadeo si --instalar-efecto --si

# Claro y sobrio, con una sola barra
bash minimo.sh --modo claro --acento azul --fondo verde --botones discreto \
  --barras una --icono debian --widgets reloj,cpu,ram,disco --si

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

El paso 18 del asistente configura la terminal en tres pantallas: tipografía, prompt y resumen.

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
(en **Reconfigurar**, opción 18), o al deshacer Minimo con `--restaurar` o `--fabrica`.

## Deshacer los cambios

| Quiero… | Comando | Qué hace |
|---|---|---|
| Volver a mi escritorio de antes | `bash minimo.sh --restaurar` | Recupera la copia guardada en `~/.config/minimo-backup` y quita todo lo de Minimo: también los temas y packs de íconos que instaló (`Minimo*`), lo que descargó en `~/.cache/minimo/` y los bordes de `kwinrc` (o devuelve tus valores si ya los tenías). |
| Dejar Plasma como recién instalado | `bash minimo.sh --fabrica` | Mueve tu configuración de KDE (apariencia, paneles, atajos, efectos, Dolphin, Konsole…) a una carpeta de respaldo. **No borra nada.** Conserva tus archivos, el idioma, el teclado, las pantallas, KWallet, el Wi-Fi y tus programas. |

Después de restaurar, **cierra sesión y vuelve a entrar** para ver el cambio completo.

Si Minimo instaló el efecto Rounded Corners, el paquete **no se desinstala**: al restaurar, Minimo
te muestra el comando para quitarlo (por ejemplo, `sudo apt remove kwin-effect-roundcorners`).
Si compiló su versión animada, tampoco la quita: te muestra este comando, que borra exactamente los
archivos que instaló (la lista la guarda CMake al instalar), y no lo ejecuta por ti:

```bash
sudo xargs rm -f < ~/.cache/minimo/efecto-bordes/src/build/install_manifest.txt
```

## Qué archivos toca

Todo queda dentro de tu carpeta personal. Minimo nunca escribe en `/usr` por su cuenta: la única
excepción es el efecto de los bordes, que instala tu gestor de paquetes (o `sudo cmake --install`,
para la versión animada) solo si respondes `s` (o usas `--instalar-efecto`).

- **Configuración de KDE** en `~/.config/`: `kdeglobals`, `kwinrc`, `plasmashellrc`,
  `plasma-org.kde.plasma.desktop-appletsrc`, `konsolerc`, `dolphinrc`, `krunnerrc`, `kcminputrc`,
  entre otros. Antes de cambiarlos, guarda una copia en `~/.config/minimo-backup/`.
- **Tus opciones** en `~/.config/minimo/minimo.conf`.
- **`~/.bashrc`:** un bloque marcado al final que carga la terminal de Minimo (ver [Terminal](#terminal)).
- **Temas y recursos** en `~/.local/share/`:
  - `color-schemes/` (`Minimo.colors` y `MinimoClaro.colors`)
  - `konsole/` (`Minimo.profile` y `Minimo.colorscheme`)
  - `kxmlgui5/` (barras de herramientas de Dolphin y Konsole)
  - `aurorae/themes/MinimoCirculos`, y la decoración del tema si elegiste uno
    (`aurorae/themes/MinimoOrchis`, `MinimoGraphite`, `MinimoGently`, con `-oscuro` en modo oscuro)
  - `kwin/effects/minimo_*`
  - `plasma/desktoptheme/minimo` y, si elegiste un tema, `minimo-orchis`, `minimo-graphite` o
    `minimo-gently`
  - `plasma/wallpapers/org.minimo.fondo`
  - `plasma/plasmoids/org.minimo.*` (reloj, monitor y entornos)
  - `fonts/Minimo/` (Jost y Mononoki)
  - `sounds/minimo-*`
  - `icons/` (Papirus, si lo descarga; `MinimoColloid*`, `MinimoTela*` o `MinimoKora` si elegiste
    otro pack; los íconos de los entornos y el del menú: el gato en `hicolor/scalable/apps/`, las
    imágenes en `hicolor/256x256/apps/`, como `minimo-menu-*`)
  - `wallpapers/Minimo/`
  - `minimo/`: `terminal.sh`, la configuración del resumen (`fastfetch.plantilla` y
    `fastfetch.jsonc`), `bin/fastfetch` si lo descargó, y los scripts `fondo-vigia.sh` y
    `ajuste-inicial.sh`
- **Temas y packs de íconos descargados** en `~/.cache/minimo/temas/` y `~/.cache/minimo/iconos/`
  (para no volver a bajarlos al reconfigurar).
- **Bordes de ventana** en `kwinrc`: el grupo `[Round-Corners]` (con `OutlineRainbow`,
  `OutlineRainbowPeriod`, `OutlineRainbowSaturation`, `OutlinePulse`, `OutlinePulsePeriod`,
  `OutlinePulseMin` y `AnimateInactiveOutline` para el arcoíris y el parpadeo) y la clave
  `kwin4_effect_shapecornersEnabled` de `[Plugins]`.
- **Efecto animado de los bordes**, solo si aceptaste compilarlo: el código, el parche y la
  compilación en `~/.cache/minimo/efecto-bordes/`, y la versión de KWin con la que se compiló en
  `~/.config/minimo/efecto-bordes.conf`.
- **`~/.local/bin/papirus-folders`**, solo si Minimo tuvo que descargarlo para cambiar el color
  de las carpetas.
- **Inicio automático** en `~/.config/autostart/`:
  - `minimo-dolphin.desktop` deja Dolphin cargado para que abra al instante.
  - `minimo-ajuste-inicial.desktop` se ejecuta una sola vez y después se borra.
  - `minimo-efecto-bordes.desktop`, solo con bordes animados: al iniciar sesión, si Plasma se
    actualizó, avisa que hay que ejecutar `bash minimo.sh --reconstruir-efecto` (con
    `~/.local/share/minimo/efecto-vigia.sh`; no compila ni pide contraseñas).
- **Servicio de usuario** en `~/.config/systemd/user/`: `minimo-fondo.path` y
  `minimo-fondo.service` conservan el reloj y los widgets si cambias el fondo con «Establecer como
  fondo», y pasan el fondo de un entorno a los demás. Recuerdan el último fondo repartido en
  `~/.local/state/minimo/fondo-sincronizado`. No usa `sudo`.

El fondo generado está en `~/.local/share/wallpapers/Minimo/`. Es una carpeta oculta: en Dolphin,
pulsa Ctrl+H para verla. Solo existe si eliges un fondo de Minimo y no «Mantener mi fondo actual».

## Problemas conocidos y soluciones

| Síntoma | Qué hacer |
|---|---|
| «No encuentro Plasma en ejecución» | Ejecuta Minimo desde una terminal dentro de tu sesión de Plasma, no por SSH ni desde otro escritorio. |
| «Tu Plasma no tiene el motor de decorados Aurorae» | Instala `kwin-style-aurorae` (o `aurorae`) y vuelve a elegir **Reconfigurar**. |
| «Falta el efecto «Rounded Corners» de KWin» | Vuelve a elegir los bordes en **Reconfigurar** (opción 7) y responde `s` para que Minimo lo instale, o instala tú el paquete que te muestra (ver [Requisitos](#requisitos)). Luego cierra sesión y vuelve a entrar. Tu elección de bordes ya está guardada. |
| El arcoíris o el parpadeo dejaron de verse (o aparece el aviso «Plasma se actualizó») | Plasma se actualizó y KWin ya no carga el efecto que compiló Minimo. Ejecuta `bash minimo.sh --reconstruir-efecto`, responde `s` y cierra sesión. |
| «No se pudo compilar o instalar el efecto» | Mira el comando que falló (suele faltar un paquete o la conexión). Tu elección está guardada; vuelve a intentarlo con `bash minimo.sh --reconstruir-efecto`. |
| «La descarga de «…» no coincide con la huella esperada (sha256)» | El archivo que llegó no es el que Minimo tiene fijado (una red que lo altera o un cambio en GitHub). Minimo lo borra y sigue sin él. Vuelve a intentarlo más tarde; si se repite, avisa en el repositorio. |
| «Minimo se detuvo a mitad (en «…»)» | Se cortó (Ctrl-C, un error, la ventana cerrada). Tu configuración de antes ya estaba guardada: vuelve a ejecutar Minimo para terminar, o `bash minimo.sh --restaurar` para volver atrás. Si Plasma se había detenido, Minimo lo vuelve a arrancar al salir. |
| «No se pudo descargar el tema» | Comprueba tu conexión y vuelve a elegir el tema en **Reconfigurar**. Mientras tanto se usa el de Minimo. |
| «No se pudieron descargar los íconos…; se usará Papirus» | Comprueba tu conexión y vuelve a elegir el pack en **Reconfigurar** (opción 4). |
| La barra de título no cambia después de elegir un tema o de cambiar el tono o el acento | KWin guarda la decoración de las ventanas mientras dura la sesión. Cierra sesión y vuelve a entrar. |
| Con el acento **Automático**, la barra de título de Orchis, Graphite o Gently Color no cambia al cambiar el fondo | Su decoración (Aurorae) toma los colores al aplicar; la barra de tareas y los menús sí siguen al acento. Elige **Reconfigurar** y pulsa **A** para volver a aplicar. |
| Las carpetas de Kora no siguen al acento al momento | Kora no puede seguir el esquema de colores: Minimo pinta sus carpetas al aplicar (también con Automático). Vuelve a aplicar con **Reconfigurar** → **A**. Colloid y Tela Circle con «Del color de acento» sí lo siguen al momento. |
| «Minimo ya se está ejecutando en otra ventana» | Cierra la otra terminal donde está abierto. Si no hay ninguna, cierra sesión y vuelve a entrar. |
| Al reconfigurar sale «Dolphin está abierto» aunque no tengas ninguna ventana de Dolphin | Lo provoca el Dolphin que Minimo deja cargado en segundo plano. Puedes ignorar el aviso: el diseño se aplica al volver a entrar en la sesión. *(Pendiente de corregir.)* |
| Los entornos Desarrollador, Juegos y Multimedia muestran el fondo normal de Plasma | Entra una vez en cada entorno y vuelve a elegir **Reconfigurar**. *(Pendiente de corregir.)* |
| Konsole o Dolphin no cambian de aspecto | Ciérralos del todo, o cierra sesión y vuelve a entrar: al cerrarse guardan su disposición anterior. |
| Una opción da «Valor no válido» | Comprueba cómo se escribe en la tabla de [Configuración](#configuración). Por ejemplo, es `discreto` y no `discretos`. |
| El asistente se ve cortado | La lista de Reconfigurar cabe en 80 columnas; algunas descripciones son más largas. Agranda la terminal a 100 columnas o más. |

## Seguridad

- **Nunca como root.** Con `sudo bash minimo.sh` (o como root) se niega antes de tocar nada.
- **Solo tu carpeta personal.** Escribe en `~/.config`, `~/.local` y `~/.cache`. La única excepción
  es el efecto de los bordes, con `sudo`, y solo si respondes `s` o usas `--instalar-efecto` (ver
  [Requisitos](#requisitos), con las comprobaciones previas).
- **Copia antes del primer cambio.** `--restaurar` devuelve tus archivos tal cual estaban, byte a
  byte, y quita lo que Minimo creó, carpetas vacías incluidas. Quedan solo la copia
  `~/.config/minimo-backup/` (para poder restaurar otra vez) y el archivo de bloqueo
  `~/.cache/minimo.lock`. Restaurar dos veces, o sin copia, no hace nada. `--fabrica` mueve tu
  configuración a `~/kde-respaldo-<fecha>`, nunca encima de otro respaldo; solo borra cachés.
- **Descargas fijadas.** Cada descarga apunta a un commit o a una versión publicada, y se comprueba
  su sha256 (`lib/descargas.sh`) antes de usarla. Esto incluye el `install.sh` de Colloid y Tela
  Circle, `papirus-folders` y fastfetch, que se ejecutan. Los enlaces simbólicos que salen del
  paquete se borran. Los SVG se recolorean con expresiones regulares (`python3 -I`), sin un
  analizador XML que resuelva entidades externas.
- **Si se corta a mitad,** Plasma (y los atajos, al restablecer) vuelven a arrancar, y Minimo dice
  cómo seguir.
- **Los servicios en segundo plano no se quedan corriendo.** `minimo-fondo` se despierta solo cuando
  Plasma guarda el escritorio, termina enseguida, no vuelve a llamar a Plasma si no hay nada que
  repartir, y sale sin hacer nada si Plasma no está. El aviso de los bordes se ejecuta una vez al
  iniciar sesión.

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

**Para actualizar una descarga** (un tema, un pack de íconos, fastfetch…): en `lib/descargas.sh`
cambia el commit (o la versión) de su URL, bájala y anota su `sha256sum`. Comprueba que el contenido
sigue teniendo lo que Minimo espera (`make test`) y, si trae un script que se ejecuta (`install.sh`,
`papirus-folders`), léelo antes. Nunca uses una rama (`main`, `master`) ni `latest`: la prueba
`seguridad_descargas_fijadas` lo impide.

**Para añadir o cambiar una plantilla:**

1. Crea o edita el archivo en `assets/`.
2. Si es nuevo, añade una línea `nombre<TAB>ruta` en `assets/MANIFEST`.
3. Úsalo desde el código con `write_file "$destino" nombre` (o `payload nombre`).
4. Si usa un marcador nuevo (`__ALGO__`), añádelo a `write_file` en `lib/render.sh`.
   `make test` falla si queda algún marcador sin reemplazar.
5. Las imágenes `.png` (como los íconos del menú en `assets/icons/menu/`) viajan en base64 dentro
   de `dist/minimo.sh`; escríbelas con `payload nombre > "$destino"`, nunca con `write_file`.
   Para sumar un ícono del menú: copia el PNG (cuadrado, de 512 px como mucho) a
   `assets/icons/menu/`, añade `menu-<clave>.png` al MANIFEST y la línea `<clave>|Nombre|…` en
   `LAUNCHERS`. Si es una silueta negra, súmala a `NEGROS` en `tools/iconos_blancos.py` y a
   `SILUETAS` en `lib/options.sh`, crea su versión blanca con `python3 -I tools/iconos_blancos.py`
   (solo la biblioteca estándar: mismo tamaño, mismo alfa, todo en blanco) y añade
   `menu-blanco-<clave>.png` al MANIFEST. `make test` comprueba que el alfa sea idéntico.

**Para añadir una opción:**

1. Añade su tabla en `lib/options.sh` (formato `clave|Nombre|descripción`).
2. Crea el paso `step_…` en `lib/wizard.sh` y añádelo a `STEPS` en `lib/flows.sh`, con lo que
   guarda en `ITEM_VARS` y su sección en `SECCIONES`. Añade su nombre a `SUMMARY_LABELS` y su
   valor a `summary_val` (`lib/wizard.sh`); Reconfigurar usa el mismo número. Si tiene una opción
   recomendada, añádela a `RECOMENDADO` (`lib/options.sh`).
3. Guarda y carga el valor en `save_state` / `load_state` (`lib/state.sh`).
4. Añade el argumento en `lib/cli.sh`.
5. Aplica el cambio en un módulo de `lib/apply/`.
6. Añade la traducción en `lib/i18n.sh` (en la misma posición en `EN_ES` y `EN_TO`).

Los cambios de cada versión están en [CHANGELOG.md](CHANGELOG.md).

## Créditos

Minimo es un script que configura Plasma; el arte de los temas, los íconos, las tipografías y el
efecto de los bordes es de sus autores. **Minimo no los redistribuye:** los descarga de sus
repositorios oficiales en tu equipo (de un commit o una versión fija, comprobada con sha256), cuando los eliges (o te dice cómo instalarlos), y cada uno
mantiene su licencia. La única excepción es el parche de Minimo para el efecto de los bordes
(`assets/rounded-corners/`), que modifica KDE-Rounded-Corners y por eso es GPL-3.0. Las vistas previas de [Capturas](#capturas) (`docs/temas.png`,
`docs/iconos.png` y `docs/bordes.png`) contienen arte de estos proyectos, bajo sus licencias.

| Proyecto | Autor | Licencia | Para qué lo usa Minimo |
|---|---|---|---|
| [KDE Plasma](https://kde.org/plasma-desktop/) y [Breeze](https://invent.kde.org/plasma/breeze) | KDE | Licencias libres por archivo (GPL, LGPL, MIT, BSD, CC0…; ver la carpeta `LICENSES/` de cada repositorio) | El escritorio sobre el que se construye todo; el tema Minimo parte del estilo Breeze de Plasma. |
| [Orchis-kde](https://github.com/vinceliuice/Orchis-kde) | vinceliuice (Vince Liuice) | GPL-3.0 | Tema del escritorio Orchis (se descarga). |
| [Graphite-kde-theme](https://github.com/vinceliuice/Graphite-kde-theme) | vinceliuice (Vince Liuice) | GPL-3.0 | Tema del escritorio Graphite (se descarga). |
| [Gently-Color-Plasma-Themes](https://github.com/L4ki/Gently-Color-Plasma-Themes) | L4ki | GPL-3.0 | Tema del escritorio Gently Color (se descarga). |
| [Papirus Icon Theme](https://github.com/PapirusDevelopmentTeam/papirus-icon-theme) | Papirus Development Team | GPL-3.0 | Íconos Papirus (se descarga si no lo tienes). |
| [papirus-folders](https://github.com/PapirusDevelopmentTeam/papirus-folders) | Papirus Development Team | MIT | Cambiar el color de las carpetas de Papirus (se descarga si no lo tienes). |
| [Colloid-icon-theme](https://github.com/vinceliuice/Colloid-icon-theme) | vinceliuice (Vince Liuice) | GPL-3.0 | Íconos Colloid (se descargan). |
| [Tela-circle-icon-theme](https://github.com/vinceliuice/Tela-circle-icon-theme) | vinceliuice (Vince Liuice) | El repositorio no incluye archivo de licencia; su `AUTHORS` cita como fuentes Tela, Numix Circle, Papirus y Paper | Íconos Tela Circle (se descargan). |
| [Kora](https://github.com/bikass/kora) | bikass | GPL-3.0 | Íconos Kora (se descargan; Minimo recolorea sus carpetas en tu equipo). |
| [KDE-Rounded-Corners](https://github.com/matinlotfali/KDE-Rounded-Corners) | Matin Lotfaliei (matinlotfali) | GPL-3.0 | El efecto de KWin que dibuja los bordes de las ventanas (se instala aparte, con tu permiso). Para el arcoíris y el parpadeo, Minimo compila en tu equipo una versión modificada: el código original en el commit `ad2247d`, más el parche [`assets/rounded-corners/minimo-animado.patch`](assets/rounded-corners/minimo-animado.patch), que es una obra derivada y se distribuye bajo la misma GPL-3.0. |
| [Klassy](https://github.com/paulmcauley/klassy) | Paul A McAuley | Varias licencias libres por archivo (GPL-2.0, GPL-3.0, MIT, BSD-3-Clause, CC0…; carpeta `LICENSES/`) | Inspiración para el contorno fino de las ventanas. No se usa ni se descarga. |
| [Jost](https://github.com/indestructible-type/Jost) | The Jost Project Authors | SIL Open Font License 1.1 | Tipografía del escritorio (se descarga de [Google Fonts](https://github.com/google/fonts/tree/main/ofl/jost)). |
| [Mononoki](https://github.com/madmalik/mononoki) | Matthias Tellen | SIL Open Font License 1.1 | Tipografía de la terminal (se descarga, o se usa tu `Mononoki.zip`). |
| [fastfetch](https://github.com/fastfetch-cli/fastfetch) | Linus Dierheimer, Carter Li y colaboradores | MIT | El resumen del sistema al abrir Konsole (se usa el tuyo o se descarga el oficial). |
