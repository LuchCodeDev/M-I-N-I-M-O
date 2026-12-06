# Cambios

## Sin publicar

### Nuevo
- **Tono del tema**: además de claro u oscuro, 9 tonos (neutro, gris, azul, verde, morado, ámbar,
  naranja, vino y cian) con las mismas paletas que los fondos. Tiñe ventanas, barras, barra de
  título y Konsole conservando la luminosidad. Opción `--tono`; se elige justo después del modo.
- **CPU con su modelo**: debajo de la barra de CPU aparece el procesador («Intel Core i5-10300H»),
  como ya se mostraba la tarjeta gráfica en VRAM.
- **Tiempo encendido**: nuevo widget del monitor (`--widgets …,encendido`), también en la
  configuración del fondo.
- **Cursor** (paso 6): Breeze o mantener el actual (`--cursor breeze|actual`).
- **Volver atrás en el asistente**: en cada pantalla, `0` regresa al paso anterior sin perder lo
  elegido; en el resumen final, `0` reabre los pasos para cambiar algo antes de instalar.
- **Orden del monitor**: «Predeterminado» o «Personalizado», donde eliges el orden de tu lista
  (`--orden ram,cpu,disco`).
- **Tipografía** (paso 15): escritorio con Minimo (Jost) o la actual (`--tipografia`); la de la
  terminal (Mononoki o la actual, `--tipografia-terminal`) se elige en el paso Terminal. Mononoki se toma del `Mononoki.zip` que haya
  junto a `minimo.sh` (el oficial o el de Nerd Fonts, del que se usa la variante Mono) o se descarga
  de su versión oficial.
- **Ver cómo se ven las tipografías**: en los pasos de tipografía (escritorio y terminal), la opción
  «Ver cómo se ven» abre una ventana con un texto de muestra en cada opción, junto a la que ya usas.
  Usa kdialog (o tu navegador si no está); las fuentes se bajan a una carpeta temporal sin
  instalarlas, y si luego las eliges se usa esa misma copia.
- **Terminal** (paso 16): tipografía de Konsole, **prompt Minimo** (usuario, máquina y carpeta en una
  línea limpia, escribes debajo, en tu color de acento; bash puro) o mantener el actual, y **resumen
  del sistema** al abrir Konsole al estilo fastfetch: logo, columna de datos en una caja con íconos
  Nerd Font (si tu tipografía los tiene) y fila de colores, todo con el acento de tu tema
  (`--prompt minimo|actual`, `--resumen si|no`). Usa el fastfetch instalado o descarga el oficial
  sin sudo.

### Cambiado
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
