# Cambios

## Sin publicar

### Nuevo
- **Seguridad** (auditoría):
  - **Descargas fijadas.** Todas las descargas (temas, packs de íconos, Papirus, `papirus-folders`,
    Jost, Mononoki y fastfetch) apuntan a un commit o a una versión publicada, y se comprueba su
    sha256 antes de usarlas (`lib/descargas.sh`). Si la huella no coincide, el archivo se borra y
    Minimo sigue como si no hubiera red. Gently Color ya no usa `git clone` de la rama `main`.
  - **Pasos con `sudo` del efecto de los bordes.** `apt remove` y `apt install` se simulan antes y
    no se ejecutan si quitarían otro paquete. En Fedora se quita con `rpm -e`, que es exacto.
    `cmake --install` se prueba antes en una carpeta de tu usuario y no se ejecuta si pisaría
    archivos de otro paquete o fuera de `/usr`.
  - **Si Minimo se corta a mitad** (Ctrl-C o un error), vuelve a arrancar Plasma y los atajos si
    los había detenido, y explica cómo seguir o restaurar.
  - **Restaurar** también quita las carpetas vacías que creó Minimo y los enlaces de `systemctl
    enable` del servicio del fondo, aunque no haya sesión de systemd.
  - **Restablecer de fábrica** nunca escribe encima de un respaldo anterior.
  - **Protecciones contra rutas vacías** en los bucles que borran o mueven carpetas.
- **Siluetas del menú también en blanco** (paso 12): las 14 siluetas negras (Arch, Debian, Fedora,
  Linux, Linux 2, Linux 3, Mandriva, Mint, Nube Linux, openSUSE, Red Hat, Ubuntu, Windows y Zorin)
  tienen versión blanca, con el mismo tamaño y la misma transparencia. Al elegir una, el paso
  **Color del ícono** (como el del gato) ofrece Automático —blanco en modo oscuro, negro en modo
  claro; el recomendado—, Blanco o Negro; con Automático, el ícono cambia al cambiar de modo.
  Reconfigurar lo muestra como «Debian · automático». Nueva opción `--color-icono
  automatico|blanco|negro` (`--gato` sigue valiendo). Las blancas se generan con
  `tools/iconos_blancos.py`, que solo usa la biblioteca estándar de Python.
- **Ícono del menú** (paso 12): además del logo de tu distribución (el recomendado) y del gato
  con su color, 21 imágenes PNG —Arch, Debian, Fedora, Linux (Tux), Mandriva, Mint, openSUSE,
  Red Hat, Ubuntu, Windows y Zorin, en silueta negra o a color— (`--icono arch`, `--icono
  ubuntu-color`…). Van incrustadas en `dist/minimo.sh` (en base64) y se instalan en
  `~/.local/share/icons/hicolor/256x256/apps/`. Se quitan terminal, hexágono, montaña, órbita,
  rombo y cuadrícula; las configuraciones (y `--icono`) que los usaban pasan al logo de tu
  distribución, que ahora es también el valor predeterminado.
- **Bordes en arcoíris y con parpadeo** (paso 7 · Ventanas): la lista de colores suma
  **Arcoíris** (colores suaves que rodean la ventana) con su movimiento —Estático, Lento (una
  vuelta cada 20 s), Medio (8 s) o Rápido (3 s)— y, para cualquier color, **Animación del borde**:
  Fijo o Parpadeo suave (cada 4 s). Solo se anima la ventana activa. Opciones `--bordes arcoiris`,
  `--arcoiris estatico|lento|medio|rapido` y `--parpadeo si|no`. Para animarlos, Minimo compila
  (si aceptas, con tu contraseña) una versión de KDE-Rounded-Corners con el parche
  `assets/rounded-corners/minimo-animado.patch` (GPL-3.0), quitando antes el paquete del PPA,
  Copr o AUR. Si dices que no o falla, la elección queda guardada y el borde se ve fijo. Nueva
  acción `--reconstruir-efecto` para después de actualizar Plasma, y un aviso al iniciar sesión
  si la versión de KWin cambió. Restaurar muestra el comando para desinstalarlo, sin ejecutarlo.
- **Íconos y carpetas** (paso 4, antes «Color de las carpetas»): elige el pack de íconos
  —Papirus, Colloid, Tela Circle o Kora (`--iconos papirus|colloid|tela|kora|actual`)— y después
  el color de sus carpetas: del acento (también Automático), uno de la lista o el original del
  pack (`--carpetas acento|original|<color>`). La variante clara u oscura sigue al modo. Colloid,
  Tela Circle y Kora se descargan una vez a `~/.cache/minimo/iconos/` y se instalan en
  `~/.local/share/icons` con nombres de Minimo; «Volver a como estaba» los quita. Las carpetas de
  Kora se recolorean desde la copia original (necesita `python3`). Si la descarga falla, se usa
  Papirus. `--carpetas actual` y las configuraciones guardadas siguen valiendo.
- **Asistente y Reconfigurar más claros**: los 19 pasos se agrupan en cuatro secciones
  (Apariencia, Ventanas, Escritorio y Sistema), las mismas en el asistente, el resumen y
  Reconfigurar. El asistente muestra arriba `Paso 5 de 19 · Apariencia`, cada paso explica en
  una línea para qué sirve y la opción recomendada lleva la marca «recomendado» (Enter la elige).
  Reconfigurar muestra el valor actual de cada opción con puntos guía, marca con «• cambiado» lo
  que cambiaste, dice cuántos cambios aplicará **A** y pregunta antes de salir con **0** si hay
  cambios sin aplicar. En cada opción, «◂ actual» señala lo que tienes ahora. Los números,
  las opciones de la línea de comandos y `minimo.conf` no cambian.
- **Tono del tema**: además de claro u oscuro, 9 tonos (neutro, gris, azul, verde, morado, ámbar,
  naranja, vino y cian) con las mismas paletas que los fondos. Tiñe ventanas, barras, barra de
  título y Konsole conservando la luminosidad. Opción `--tono`; se elige justo después del modo.
- **CPU con su modelo**: debajo de la barra de CPU aparece el procesador («Intel Core i5-10300H»),
  como ya se mostraba la tarjeta gráfica en VRAM.
- **Tiempo encendido**: nuevo widget del monitor (`--widgets …,encendido`), también en la
  configuración del fondo.
- **Cursor** (paso 8): Breeze o mantener el actual (`--cursor breeze|actual`).
- **Volver atrás en el asistente**: en cada pantalla, `0` regresa al paso anterior sin perder lo
  elegido; en el resumen final, `0` reabre los pasos para cambiar algo antes de instalar.
- **Orden del monitor**: «Predeterminado» o «Personalizado», donde eliges el orden de tu lista
  (`--orden ram,cpu,disco`).
- **Tipografía** (paso 17): escritorio con Minimo (Jost) o la actual (`--tipografia`); la de la
  terminal (Mononoki o la actual, `--tipografia-terminal`) se elige en el paso Terminal. Mononoki se toma del `Mononoki.zip` que haya
  junto a `minimo.sh` (el oficial o el de Nerd Fonts, del que se usa la variante Mono) o se descarga
  de su versión oficial.
- **Ver cómo se ven las tipografías**: en los pasos de tipografía (escritorio y terminal), la opción
  «Ver cómo se ven» abre una ventana con un texto de muestra en cada opción, junto a la que ya usas.
  Usa kdialog (o tu navegador si no está); las fuentes se bajan a una carpeta temporal sin
  instalarlas, y si luego las eliges se usa esa misma copia.
- **Terminal** (paso 18): tipografía de Konsole, **prompt Minimo** (usuario, máquina y carpeta en una
  línea limpia, escribes debajo, en tu color de acento; bash puro) o mantener el actual, y **resumen
  del sistema** al abrir Konsole al estilo fastfetch: logo, columna de datos en una caja con íconos
  Nerd Font (si tu tipografía los tiene) y fila de colores, todo con el acento de tu tema
  (`--prompt minimo|actual`, `--resumen si|no`). Usa el fastfetch instalado o descarga el oficial
  sin sudo.
- **El mismo fondo en todos los entornos**: si cambias el fondo en un entorno de escritorio, los
  demás toman esa misma imagen, pantalla por pantalla (cada monitor conserva el suyo). Lo hace el
  vigilante del fondo, que guarda el último fondo repartido en `~/.local/state/minimo/`.
- **Tema del escritorio** (paso 5): Minimo (Breeze), Orchis, Graphite o Gently Color
  (`--tema minimo|orchis|graphite|gently`). Se descargan una vez a `~/.cache/minimo/temas/` sin
  contraseña y solo se usan su estilo de Plasma y su decoración de ventanas, con los colores de
  Minimo; la variante clara u oscura sigue al modo. Con un tema, «Íconos actuales» pasa a ser
  «Los del tema». Si la descarga falla, se queda el tema de Minimo. Cada vez que instalas o
  reconfiguras, el tema se recolorea desde la copia original: fondos de barra, menús y globos de
  ayuda pasan a las clases del esquema de colores (siguen modo, tono y acento, también el
  Automático) y la barra de título toma los colores de Minimo, con un contorno suave del tono.
  Máscaras, sombras e íconos del tema no se tocan; `.svgz` incluidos. Necesita `python3`.
- **Bordes de ventana** (paso 7): una línea fina de color alrededor de cada ventana, sin brillo
  (`--bordes no|tema|acento|<color>|#RRGGBB`): según el tema (modo y tono), del color de acento
  (también con Automático), de un color de la lista o uno propio. Usa el efecto de KWin
  «Rounded Corners», que es opcional. Si falta, el paso de bordes muestra los comandos exactos y
  pregunta si instalarlo ahora (`[s/N]`, Enter = no): con `s`, `sudo` te pide la contraseña en la
  terminal (Kubuntu/Ubuntu con el PPA, KDE neon con los paquetes `-neon`, Fedora con Copr,
  versión `-x11` en X11; en Arch, `paru` o `yay` si los tienes). En otras distribuciones, sin
  `sudo` o si dices que no, Minimo solo muestra cómo instalarlo; si la instalación falla, guarda tu
  elección y sigue. Sin menú, solo con `--instalar-efecto`. Restaurar no desinstala el paquete:
  muestra el comando para quitarlo.

### Documentación
- **README con vistas previas y créditos.** Tres imágenes nuevas en `docs/`, generadas con los
  archivos reales que Minimo descarga y recolorea (en una carpeta de prueba, no en un escritorio):
  `temas.png` (Minimo, Orchis, Graphite y Gently Color en claro y oscuro, y en los tonos vino, azul
  y verde), `iconos.png` (Papirus, Colloid, Tela Circle y Kora, con sus carpetas en cada color) y
  `bordes.png` (ilustración de los bordes de ventana con los colores exactos que calcula Minimo).
  El README las marca como vista previa o ilustración. También se actualizan las características
  (fondo sincronizado entre entornos, `sudo` solo para el efecto opcional de los bordes), el texto
  real del asistente y de Reconfigurar, los comandos del efecto Rounded Corners por distribución,
  qué se deshace al restaurar y nuevos problemas conocidos. Los créditos pasan a una tabla con
  autor, enlace y licencia de cada proyecto, comprobada en su repositorio, y aclaran que Minimo los
  descarga de sus repositorios oficiales y no los redistribuye.

### Cambiado
- **Reconfigurar** tiene ahora 19 opciones: Tema (5) y Bordes (7) se suman junto a los Botones, y
  Cursor y las siguientes se corren dos números (Cursor es la 8; Terminal, la 18).
- El cursor ya no se cambia a Breeze a la fuerza: «Mantener el actual» conserva el tuyo, y
  «Volver a como estaba» devuelve el cursor de antes.
- La decoración de las ventanas se decide en un solo lugar (antes se escribía dos veces).
- «Círculos discretos» pasa a **Íconos discretos**: cerrar, maximizar y minimizar en gris, sin círculos.
- Las opciones «Minimalista» se llaman **Minimo**.
- Se quita la opción de Dolphin «Como tu imagen»: Minimo es para cualquier persona.
- Los entornos de escritorio se ven siempre en la barra (con una sola barra quedaban ocultos).

### Corregido
- «Minimo ya se está ejecutando en otra ventana» después de cerrar la terminal: Dolphin precargado
  (y plasmashell al reiniciarlo) heredaban el bloqueo y lo mantenían hasta cerrar sesión.
- Widgets del escritorio ilegibles en modo claro sobre fotos oscuras: ahora el texto se elige
  según la imagen de fondo (claro sobre fondos oscuros, casi negro sobre fondos claros).

### Estructura
- El script de un solo archivo se separa en `lib/` (21 módulos) y `assets/` (47 plantillas).
- `build.sh` vuelve a generar `dist/minimo.sh` como un único archivo. En el primer paso
  el resultado fue idéntico byte a byte al original.
- Pruebas en `tests/run.sh`, `Makefile`, `.shellcheckrc`, `.editorconfig` y CI en GitHub Actions.

### Limpieza (sin cambios de comportamiento)
- `shellcheck` sin avisos: helper `msg` en lugar de `echo "$(T …)"`, variables sin usar
  eliminadas (`w`, `saveSel`), índices aritméticos simplificados.
- `MINIMO_SOURCE_ONLY=1` permite cargar las funciones sin ejecutar nada (para pruebas).
- La ayuda de la cabecera incluye `--entornos`.
