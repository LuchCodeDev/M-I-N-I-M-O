#@ lib/preview.sh — Muestra de las tipografías en una ventana aparte
# Las fuentes de la muestra se bajan a $TMPROOT/muestra (no se instala nada); si luego las eliges,
# la instalación usa esas mismas copias en vez de bajarlas otra vez.
PREVIEW_PID=""

sample_jost() {  # → ruta de Jost para la muestra; vacío si no se pudo conseguir
  local f="$D/fonts/Minimo/Jost.ttf" t="$TMPROOT/muestra/Jost.ttf"
  if is_ttf "$f"; then echo "$f"; return 0; fi
  if ! is_ttf "$t"; then
    mkdir -p "$TMPROOT/muestra"
    fetch "$JOST_URL" "$t" || true
    is_ttf "$t" || { rm -f "$t"; return 0; }
  fi
  echo "$t"
}

sample_mononoki() {  # → ruta de Mononoki (regular) para la muestra; vacío si no se pudo conseguir
  local dir="$D/fonts/Minimo" t="$TMPROOT/muestra" f zip
  for f in "$dir/mononoki-Regular.ttf" "$dir/MononokiNerdFontMono-Regular.ttf" \
           "$t/mononoki-Regular.ttf" "$t/MononokiNerdFontMono-Regular.ttf"; do
    if is_ttf "$f"; then echo "$f"; return 0; fi
  done
  mkdir -p "$t"
  zip=$(mononoki_zip)
  if [[ -n "$zip" ]]; then unzip_ttf "$zip" "$t" '*mononoki-Regular.ttf' '*MononokiNerdFontMono-Regular.ttf'; fi
  if ! is_ttf "$t/mononoki-Regular.ttf" && ! is_ttf "$t/MononokiNerdFontMono-Regular.ttf"; then
    if [[ -s "$t/mononoki.zip" ]] || fetch "$MONONOKI_URL" "$t/mononoki.zip"; then
      unzip_ttf "$t/mononoki.zip" "$t" '*mononoki-Regular.ttf'
    fi
  fi
  for f in "$t/mononoki-Regular.ttf" "$t/MononokiNerdFontMono-Regular.ttf"; do
    if is_ttf "$f"; then echo "$f"; return 0; fi
  done
  return 0
}

font_family_of() {  # ruta.ttf → nombre de familia con el que la muestra la pide
  case "${1##*/}" in
    Jost*) echo Jost ;;
    MononokiNerdFontMono*) echo "Mononoki Nerd Font Mono" ;;
    *) echo mononoki ;;
  esac
}

desktop_font_now() {  # la tipografía de tu escritorio (la de antes de Minimo si ya tienes Jost)
  local f; f=$(kr kdeglobals General font)
  [[ "$f" == Jost,* ]] && f=$(ini_get "$BACKUP_DIR/kdeglobals" General font)
  f=${f%%,*}; f=${f//[^[:alnum:] _-]/}
  echo "${f:-Noto Sans}"
}

term_font_now() {  # la tipografía de tu terminal (la de antes de Minimo si ya usas su perfil)
  local p f=""
  p=$(kr konsolerc "Desktop Entry" DefaultProfile)
  [[ "$p" == Minimo.profile ]] && p=$(ini_get "$BACKUP_DIR/konsolerc" "Desktop Entry" DefaultProfile)
  [[ -n "$p" && "$p" != Minimo.profile && -f "$D/konsole/$p" ]] && f=$(ini_get "$D/konsole/$p" Appearance Font)
  [[ -n "$f" ]] || f=$(kr kdeglobals General fixed)
  f=${f%%,*}; f=${f//[^[:alnum:] _-]/}
  echo "${f:-Hack}"
}

preview_block() {  # nombre familia(vacía = no se pudo bajar) clase → un bloque de la muestra en HTML
  local name=$1 fam=$2 kind=$3 h=${HOSTNAME:-$(uname -n)}
  printf '<p style="color:#888888; font-size:10pt; margin-top:14px">%s</p>\n' "$name"
  if [[ -z "$fam" ]]; then
    printf '<p style="color:#888888">%s</p>\n' "$(T "No se pudo descargar la muestra.")"
  elif [[ "$kind" == escritorio ]]; then
    printf '<p style="font-family:'"'%s'"'; font-size:20pt; margin:0">%s</p>\n' "$fam" "$(T "Configuración del sistema")"
    printf '<p style="font-family:'"'%s'"'; font-size:12pt; margin:4px 0 0 0">%s<br>%s</p>\n' "$fam" \
      "$(T "Archivo · Editar · Ver · Ayuda — Documentos, Descargas y Música")" "Aa Bb Cc Ññ Áé 0123456789"
  else
    printf '<pre style="font-family:'"'%s'"'; font-size:13pt; margin:0">%s@%s  ~/%s\n&#10095; ls -la\n0O 1lI {} [] () =&gt; != &lt;=</pre>\n' \
      "$fam" "$(id -un)" "${h%%.*}" "$(T "Documentos")"
  fi
}

preview_html() {  # clase → el contenido de la muestra (escritorio | terminal)
  local j m
  if [[ "$1" == escritorio ]]; then
    j=$(sample_jost)
    printf '<qt><h3>%s</h3>\n' "$(T "Tipografía del escritorio")"
    preview_block "$(name_of FUENTES minimo)" "${j:+$(font_family_of "$j")}" escritorio
    preview_block "$(name_of FUENTES actual) ($(desktop_font_now))" "$(desktop_font_now)" escritorio
  else
    m=$(sample_mononoki)
    printf '<qt><h3>%s</h3>\n' "$(T "Tipografía de la terminal")"
    preview_block "$(name_of TERMFONTS mononoki)" "${m:+$(font_family_of "$m")}" terminal
    preview_block "$(name_of TERMFONTS actual) ($(term_font_now))" "$(term_font_now)" terminal
  fi
  printf '</qt>\n'
}

preview_page() {  # clase archivo.html → página para el navegador, con las fuentes incrustadas
  local kind=$1 out=$2 f
  {
    printf '<!DOCTYPE html><html><head><meta charset="utf-8"><title>Minimo</title><style>\n'
    printf 'body{font-family:sans-serif;margin:32px;background:#1f2229;color:#e4e7ee}\n'
    for f in "$TMPROOT/muestra/Jost.ttf" "$D/fonts/Minimo/Jost.ttf" "$TMPROOT/muestra/mononoki-Regular.ttf" \
             "$D/fonts/Minimo/mononoki-Regular.ttf" "$TMPROOT/muestra/MononokiNerdFontMono-Regular.ttf" \
             "$D/fonts/Minimo/MononokiNerdFontMono-Regular.ttf"; do
      is_ttf "$f" || continue
      printf '@font-face{font-family:"%s";src:url(data:font/ttf;base64,%s)}\n' "$(font_family_of "$f")" "$(base64 -w0 "$f")"
    done
    printf '</style></head><body>\n'
    preview_html "$kind" | sed 's#^<qt>##; s#^</qt>$##'
    printf '</body></html>\n'
  } > "$out"
}

close_preview() {  # cierra la ventana de la muestra si sigue abierta
  if [[ -n "$PREVIEW_PID" ]]; then kill "$PREVIEW_PID" 2>/dev/null || true; fi
  PREVIEW_PID=""; return 0
}

show_preview() {  # clase → abre la muestra en otra ventana (kdialog o, si no está, el navegador)
  local kind=$1 dir="$TMPROOT/muestra" html title
  close_preview
  mkdir -p "$dir"
  printf '\n   %s%s%s\n' "$DIM" "$(T "Preparando la muestra…")" "$R"
  title="Minimo · $(T "Tipografías")"
  if [[ -z "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]]; then
    PREVIEW_MSG=$(T "No hay escritorio gráfico para abrir la muestra.")
  elif command -v kdialog >/dev/null; then
    html=$(preview_html "$kind")
    # las fuentes de la muestra se ven sin instalarlas: fontconfig las lee de la carpeta temporal
    printf '<?xml version="1.0"?>\n<!DOCTYPE fontconfig SYSTEM "fonts.dtd">\n<fontconfig>\n  <include ignore_missing="yes">/etc/fonts/fonts.conf</include>\n  <dir>%s</dir>\n</fontconfig>\n' \
      "$dir" > "$dir/fonts.conf"
    FONTCONFIG_FILE="$dir/fonts.conf" kdialog --title "$title" --msgbox "$html" >/dev/null 2>&1 9>&- &
    PREVIEW_PID=$!
    PREVIEW_MSG=$(T "La muestra se abrió en otra ventana; elige aquí cuando quieras.")
  elif command -v xdg-open >/dev/null; then
    preview_page "$kind" "$dir/muestra-$kind.html"
    xdg-open "$dir/muestra-$kind.html" >/dev/null 2>&1 9>&- &
    PREVIEW_MSG=$(T "La muestra se abrió en tu navegador; elige aquí cuando quieras.")
  else
    PREVIEW_MSG=$(T "No se pudo abrir una ventana para la muestra.")
  fi
  return 0
}

pick_font() {  # array clase título subtítulo clave-actual → como pick, con «Ver cómo se ven»
  local p_arr=$1 p_kind=$2 p_title=$3 p_sub=$4 p_cur=$5
  PREVIEW_MSG=""
  while true; do
    [[ -n "$PREVIEW_MSG" ]] && PICK_NOTE="   $DIM$PREVIEW_MSG$R"
    pick "$p_arr" none "$p_title" "$p_sub" "$p_cur"
    PICK_NOTE=""
    if [[ $GO_BACK -eq 0 && "$PICKED" == ver ]]; then show_preview "$p_kind"; continue; fi
    close_preview
    return 0
  done
}
