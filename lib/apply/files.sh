#@ lib/apply/files.sh — Archivos del tema, descargas y carpetas
is_ours() { [[ -f "$1" ]] && grep -q '<!-- minimo -->' "$1"; }

# =========================================================================================
#  Aplicar
# =========================================================================================
apply_files() {
  say "Preparando el tema · $(mode_text) · acento $A_NAME"
  mkdir -p "$D/color-schemes" "$D/konsole" "$D/wallpapers/Minimo" "$D/minimo"
  write_file "$D/color-schemes/$SCHEME.colors" "$([[ $S_MODO == claro ]] && echo colors.light || echo colors.dark)"
  write_file "$D/konsole/Minimo.colorscheme"   "$([[ $S_MODO == claro ]] && echo konsole.light || echo konsole.dark)"
  tint_file "$D/color-schemes/$SCHEME.colors"; tint_file "$D/konsole/Minimo.colorscheme"
  write_file "$D/konsole/Minimo.profile"       konsole.profile

  # versiones anteriores dibujaban el reloj y el monitor como widgets sueltos: ya no hacen falta
  rm -rf -- "$D/plasma/plasmoids/org.minimo.clock" "$D/plasma/plasmoids/org.minimo.monitor"

  # fondo de pantalla de Minimo: imagen + reloj + monitor, en su sitio exacto
  local WP="$D/plasma/wallpapers/org.minimo.fondo"
  rm -rf -- "$WP"
  write_file "$WP/metadata.json"            wp.metadata.json
  write_file "$WP/contents/ui/main.qml"     wp.main.qml
  write_file "$WP/contents/ui/Meter.qml"    wp.Meter.qml
  write_file "$WP/contents/ui/ImageResolver.qml" wp.ImageResolver.qml
  write_file "$WP/contents/ui/config.qml"   wp.config.qml
  write_file "$WP/contents/config/main.xml" wp.main.xml
  write_file "$WP/contents/code/stats.sh"   wp.stats.sh
  chmod +x "$WP/contents/code/stats.sh"

  install_effects

  local T="$D/plasma/desktoptheme/minimo"
  rm -rf "$T"
  write_file "$T/metadata.json"          desktoptheme.json
  write_file "$T/widgets/tasks.svg"      tasks.svg
  rm -f "$HOME/.cache/plasma_theme_minimo"* 2>/dev/null || true

  local HI="$D/icons/hicolor/scalable/apps"
  rm -f "$D/wallpapers/Minimo/"minimo* "$HI/"minimo-menu-* "$D/icons/hicolor/256x256/apps/"minimo-menu-*
  WALL=""
  if [[ "$S_FONDO" != actual ]]; then
  WALL="$D/wallpapers/Minimo/minimo-$S_MODO-$WALL_KEY-${ACCHEX#\#}.svg"   # nombre único: Plasma recarga
  write_file "$WALL" wallpaper.svg
  if command -v rsvg-convert >/dev/null && rsvg-convert -w 3840 "$WALL" -o "${WALL%.svg}.png"; then
    rm -f "$WALL"; WALL="${WALL%.svg}.png"
  elif command -v magick >/dev/null && magick -background none "$WALL" -resize 3840x "${WALL%.svg}.png" 2>/dev/null; then
    rm -f "$WALL"; WALL="${WALL%.svg}.png"
  fi
  fi
  # entornos de escritorio: widget e íconos
  local E="$D/plasma/plasmoids/org.minimo.entornos" k
  rm -rf -- "$E" "$HI/"minimo-entorno-*
  if [[ "$S_ENTORNOS" == si ]]; then
    write_file "$E/metadata.json"            ent.metadata.json
    write_file "$E/contents/ui/main.qml"     ent.main.qml
    write_file "$E/contents/config/main.xml" ent.main.xml
    ENT_STAMP=$(date +%s)
    for k in normal dev juegos multimedia; do write_file "$HI/minimo-entorno-$k-$ENT_STAMP.svg" "ent.icon-$k.svg"; done
  fi

  if [[ "$S_ICONO" == distro ]]; then
    LAUNCHER_ICON=$(distro_logo)
  elif [[ "$S_ICONO" != gato ]]; then
    icono_png
  else
    # ícono con nombre propio: Plasma lo recolorea con el acento (también en modo automático)
    LAUNCHER_ICON="minimo-menu-$S_ICONO-$S_MODO-${ACCHEX#\#}-${GATO_HEX#\#}-$(date +%s)"
    write_file "$HI/$LAUNCHER_ICON.svg" "icon-$S_ICONO.svg"
    rm -f "$HOME/.cache/icon-cache.kcache"
  fi
  return 0
}
icono_png() {  # una de las imágenes del menú: va a hicolor/256x256 (Plasma la escala a la barra)
  local dir="$D/icons/hicolor/256x256/apps" f png="menu-$S_ICONO.png" color=""
  if [[ " $SILUETAS " == *" $S_ICONO "* ]]; then           # silueta: en blanco o negro, como el gato
    color="-$ICONO_TINTA"; [[ "$ICONO_TINTA" == blanco ]] && png="menu-blanco-$S_ICONO.png"
  fi
  LAUNCHER_ICON="minimo-menu-$S_ICONO$color-$(date +%s)"   # nombre nuevo cada vez: Plasma no reutiliza la caché
  f="$dir/$LAUNCHER_ICON.png"
  mkdir -p "$dir"
  payload "$png" > "$f"
  rm -f "$HOME/.cache/icon-cache.kcache"
  # sin el índice de hicolor, Plasma no busca en esa carpeta: entonces, la ruta del archivo
  if [[ ! -f /usr/share/icons/hicolor/index.theme && ! -f "$D/icons/hicolor/index.theme" ]]; then LAUNCHER_ICON=$f; fi
  return 0
}

apply_downloads() {
  FONT="$D/fonts/Minimo/Jost.ttf"
  if [[ "$S_FUENTE" == minimo && ! -s "$FONT" ]]; then
    mkdir -p "$D/fonts/Minimo"
    if is_ttf "$TMPROOT/muestra/Jost.ttf"; then cp "$TMPROOT/muestra/Jost.ttf" "$FONT"   # la de la muestra
    else say "Descargando fuente Jost"; descargar jost "$FONT" || true; fi
    if [[ -s "$FONT" && $(stat -c%s "$FONT") -gt 50000 ]] && [[ "$(head -c4 "$FONT" | od -An -tx1 | tr -d ' \n')" == 00010000 ]]; then
      fc-cache -f "$D/fonts" >/dev/null 2>&1 || true
      mark_download jost
    else
      rm -f "$FONT"; warn "No se pudo bajar Jost; se usará la fuente del sistema."
    fi
  fi
  [[ "$S_FUENTE_TERM" == mononoki ]] && install_mononoki
  iconos_preparar                 # Colloid, Tela Circle o Kora (si falla la descarga, Papirus)
  [[ "$S_ICONOS" == papirus ]] && apply_downloads_papirus
  return 0
}
apply_downloads_papirus() {  # Papirus y papirus-folders (en tu carpeta personal, sin contraseña)
  local free_mb; free_mb=$(df -Pm "$HOME" | awk 'NR==2 {print $4}')
  if [[ ! -d "$D/icons/Papirus-Dark" && "${free_mb:-0}" -lt 800 ]]; then
    warn "Poco espacio libre (${free_mb:-?} MB); no se descargan los iconos Papirus."
  elif [[ ! -d "$D/icons/Papirus-Dark" && -d /usr/share/icons/Papirus-Dark && -d /usr/share/icons/Papirus ]]; then
    say "Usando los iconos Papirus que ya tienes (sin descargar)"
    mkdir -p "$D/icons"; cp -r /usr/share/icons/Papirus /usr/share/icons/Papirus-Dark "$D/icons/"
    mark_download papirus
  elif [[ ! -d "$D/icons/Papirus-Dark" ]]; then
    say "Descargando iconos Papirus (una sola vez)"
    local TMP="$TMPROOT/papirus"; mkdir -p "$TMP"
    if descargar papirus "$TMP/p.tgz"; then
      mkdir -p "$TMP/src"
      tar -xzf "$TMP/p.tgz" -C "$TMP/src" --strip-components=1 --wildcards '*/Papirus/*' '*/Papirus-Dark/*' 2>/dev/null || true
      if [[ -d "$TMP/src/Papirus-Dark" && -d "$TMP/src/Papirus" ]]; then
        mkdir -p "$D/icons"
        cp -r "$TMP/src/Papirus" "$TMP/src/Papirus-Dark" "$D/icons/"
        mark_download papirus
      fi
    fi
    rm -rf -- "$TMP"
  fi
  local PF="$HOME/.local/bin/papirus-folders"
  if [[ -d "$D/icons/Papirus-Dark" && ! -x "$PF" ]]; then
    mkdir -p "$HOME/.local/bin"
    if descargar papirus-folders "$PF"; then     # se ejecuta: commit fijado y sha256
      chmod +x "$PF"; mark_download papirus-folders
    fi
  fi
  return 0
}

is_ttf() { [[ -s "$1" && "$(head -c4 "$1" | od -An -tx1 | tr -d ' \n')" == 00010000 ]]; }
unzip_ttf() {  # zip destino patrón… → extrae solo los .ttf que coinciden (con unzip o, si no está, con python3)
  local zip=$1 dest=$2; shift 2
  if command -v unzip >/dev/null; then
    unzip -qjo "$zip" "$@" -d "$dest" >/dev/null 2>&1 || true   # 11 = algún patrón sin coincidencias
  elif command -v python3 >/dev/null; then
    python3 -I - "$zip" "$dest" "$@" <<'PYEOF' || true
import fnmatch, os, sys, zipfile
with zipfile.ZipFile(sys.argv[1]) as z:
    for n in z.namelist():
        b = os.path.basename(n)
        if b and any(fnmatch.fnmatchcase(n, p) for p in sys.argv[3:]):
            with open(os.path.join(sys.argv[2], b), "wb") as f: f.write(z.read(n))
PYEOF
  fi
  return 0
}
mononoki_family() {  # familia de Mononoki instalada: la oficial o la Nerd Font Mono (vacío si no hay)
  local dir="$D/fonts/Minimo"
  if is_ttf "$dir/mononoki-Regular.ttf"; then echo mononoki
  elif is_ttf "$dir/MononokiNerdFontMono-Regular.ttf"; then echo "Mononoki Nerd Font Mono"
  fi
  return 0
}
mononoki_zip() {  # el Mononoki.zip que esté junto a minimo.sh (oficial o Nerd Font); vacío si no hay
  local z
  for z in "${MINIMO_ROOT:-}/Mononoki.zip" "$(dirname -- "${BASH_SOURCE[-1]:-$0}")/Mononoki.zip"; do
    if [[ -f "$z" ]]; then echo "$z"; return 0; fi
  done
  return 0
}
install_mononoki() {  # tipografía de la terminal: Mononoki (licencia OFL)
  local dir="$D/fonts/Minimo" zip=""
  [[ -n "$(mononoki_family)" ]] && return 0
  say "Instalando la tipografía Mononoki"
  mkdir -p "$dir"
  zip=$(mononoki_zip)
  if [[ -n "$zip" ]]; then unzip_ttf "$zip" "$dir" '*mononoki-*.ttf' '*MononokiNerdFontMono-*.ttf'; fi
  if [[ -z "$(mononoki_family)" ]]; then   # sin zip o sin Mononoki dentro: la versión oficial
    zip="$TMPROOT/muestra/mononoki.zip"     # si ya se bajó para la muestra, no se baja otra vez
    if [[ -s "$zip" ]] || { mkdir -p "$TMPROOT/muestra"; descargar mononoki "$zip"; }; then
      unzip_ttf "$zip" "$dir" '*mononoki-*.ttf'
    fi
  fi
  if [[ -n "$(mononoki_family)" ]]; then
    fc-cache -f "$D/fonts" >/dev/null 2>&1 || true
    mark_download mononoki
  else
    rm -f "$dir"/mononoki-*.ttf "$dir"/MononokiNerdFontMono-*.ttf
    warn "No se pudo instalar Mononoki; la terminal conserva su tipografía."
  fi
  return 0
}

apply_folders() {
  if [[ "$S_ICONOS" == actual ]]; then say "Íconos y carpetas · $(name_of ICON_PACKS actual)"; return 0; fi
  if [[ "$S_ICONOS" != papirus ]]; then apply_iconos; return 0; fi
  iconos_quitar                                 # Papirus: fuera los otros packs que hubiera puesto Minimo
  if [[ ! -d "$D/icons/Papirus-Dark" ]]; then
    warn "Iconos Papirus no disponibles; se usará Breeze."
    ICON_THEME=$ICON_FALLBACK; return 0
  fi
  say "Íconos y carpetas · $(carpetas_text)"
  local PF="$HOME/.local/bin/papirus-folders" t tdir cur
  if [[ -x "$PF" ]]; then
    for t in Papirus-Dark Papirus; do
      tdir=""
      if [[ -d "$HOME/.icons/$t" ]]; then tdir="$HOME/.icons/$t"; elif [[ -d "$D/icons/$t" ]]; then tdir="$D/icons/$t"; fi
      [[ -n "$tdir" ]] || continue
      # si el tema ya era tuyo, se guarda su color original una sola vez
      if ! was_downloaded papirus && [[ ! -f "$BACKUP_DIR/.carpetas-$t" ]]; then
        cur=$(basename "$(readlink -f "$tdir/48x48/places/folder.svg" 2>/dev/null)" .svg); cur=${cur##*-}
        if [[ "$cur" =~ ^[a-z]+$ ]]; then echo "$cur" > "$BACKUP_DIR/.carpetas-$t"; fi
      fi
      if [[ "$S_CARPETAS" == original ]]; then run_pf -D --theme "$t"; else run_pf -C "$F_COLOR" --theme "$t"; fi
    done
  else
    warn "No se pudo cambiar el color de las carpetas."
  fi
  rm -f "$HOME/.cache/icon-cache.kcache"
  return 0
}

