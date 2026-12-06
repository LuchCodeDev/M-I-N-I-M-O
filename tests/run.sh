#!/usr/bin/env bash
# Pruebas de Minimo. No necesitan KDE: usan un HOME temporal y comandos simulados,
# así que nunca tocan tu escritorio.
#
#   tests/run.sh            todas las pruebas
#   tests/run.sh render     solo las que contienen «render» en el nombre
# shellcheck disable=SC2016  # el código entre comillas simples se evalúa dentro de minimo, a propósito
set -uo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
FILTER=${1:-}
PASS=0; FAIL=0; SKIP=0; FAILED=()

if [[ $EUID -eq 0 ]]; then
  echo "Ejecuta las pruebas como usuario normal (Minimo se niega a correr como root)." >&2; exit 2
fi

WORK=$(mktemp -d "${TMPDIR:-/tmp}/minimo-test.XXXXXX")
trap 'rm -rf -- "$WORK"' EXIT
STUBS="$WORK/bin"; mkdir -p "$STUBS"
for c in kwriteconfig6 kreadconfig6 qdbus6 plasma-apply-colorscheme plasma-apply-desktoptheme plasma-apply-cursortheme; do
  printf '#!/bin/sh\necho "%s $*" >> "%s/calls.log"\nexit 0\n' "$c" "$WORK" > "$STUBS/$c"
  chmod +x "$STUBS/$c"
done

BUNDLE="$WORK/minimo.sh"
"$ROOT/build.sh" "$BUNDLE" >/dev/null || { echo "build.sh falló" >&2; exit 1; }

# Ejecuta minimo en un entorno aislado. $1 = dev | bundle; el resto, argumentos.
run_minimo() {
  local which=$1; shift
  local script="$ROOT/minimo.sh"; [[ "$which" == bundle ]] && script="$BUNDLE"
  local home="$WORK/home-$RANDOM"; mkdir -p "$home"
  env -i HOME="$home" PATH="$STUBS:/usr/bin:/bin:/usr/local/bin" MINIMO_LANG="${MINIMO_LANG:-es}" \
    TMPDIR="$WORK" bash "$script" "$@" </dev/null
}

# Carga todas las funciones (sin ejecutar el menú) y corre el código de $2. $1 = dev | bundle.
in_minimo() {
  local script="$ROOT/minimo.sh"; [[ "$1" == bundle ]] && script="$BUNDLE"
  local home="$WORK/home-$RANDOM"; mkdir -p "$home"
  env -i HOME="$home" PATH="$STUBS:/usr/bin:/bin:/usr/local/bin" MINIMO_LANG="${MINIMO_LANG:-es}" \
    TMPDIR="$WORK" MINIMO_SOURCE_ONLY=1 OUT="$WORK" ROOT="$ROOT" bash -c "source \"$script\"; $2" </dev/null
}

t() {  # nombre función
  [[ -z "$FILTER" || "$1" == *"$FILTER"* ]] || return 0
  local out rc
  out=$("$2" 2>&1); rc=$?
  if [[ $rc -eq 0 ]]; then PASS=$((PASS+1)); printf '  ✓ %s\n' "$1"
  elif [[ $rc -eq 77 ]]; then SKIP=$((SKIP+1)); printf '  - %s (omitida: %s)\n' "$1" "$out"
  else FAIL=$((FAIL+1)); FAILED+=("$1"); printf '  ✗ %s\n%s\n' "$1" "$(tail -n 20 <<<"$out" | sed 's/^/      /')"
  fi
}

# --- Estructura ----------------------------------------------------------------------

test_build_syntax() { bash -n "$BUNDLE"; }

test_manifest_matches_files() {
  local listed on_disk
  listed=$(cut -f2 "$ROOT/assets/MANIFEST" | sort)
  on_disk=$(cd "$ROOT/assets" && find . -type f ! -name MANIFEST | sed 's|^\./||' | sort)
  diff <(echo "$listed") <(echo "$on_disk") && [[ -z "$(cut -f1 "$ROOT/assets/MANIFEST" | sort | uniq -d)" ]]
}

test_order_lists_every_lib() {
  local listed on_disk
  listed=$(grep -v '^@' "$ROOT/lib/ORDER" | sort)
  on_disk=$(cd "$ROOT" && find lib -name '*.sh' | sort)
  diff <(echo "$listed") <(echo "$on_disk")
}

test_referenced_assets_exist() {  # cada write_file/payload del código apunta a un recurso del MANIFEST
  local ref glob ok=0 name
  while read -r ref; do
    glob=$(sed -E 's/\$\{?[A-Za-z_]+\}?/*/g' <<<"$ref")
    local found=0
    while IFS=$'\t' read -r name _; do
      # shellcheck disable=SC2053  # comparación con comodines a propósito
      [[ "$name" == $glob ]] && { found=1; break; }
    done < "$ROOT/assets/MANIFEST"
    [[ $found -eq 1 ]] || { echo "sin recurso para: $ref"; ok=1; }
  done < <(grep -rhoE '(write_file "[^"]+" +|payload +)"?[A-Za-z0-9.$_{}-]+' "$ROOT/lib" \
             | sed -E 's/^(write_file "[^"]+" +|payload +)"?//' | grep -vE '^\$(2)?$' | sort -u)  # "$(…)" se elige en tiempo de ejecución
  # icon-$S_ICONO.svg: cada ícono propio necesita su SVG
  local k
  for k in montana orbita rombo terminal gato hexagono; do
    grep -q "^icon-$k.svg	" "$ROOT/assets/MANIFEST" || { echo "falta icon-$k.svg"; ok=1; }
  done
  return $ok
}

test_dev_and_bundle_payloads_identical() {
  local a b
  local code='while IFS=$(printf "\t") read -r n _; do echo "== $n"; payload "$n"; done < "$ROOT/assets/MANIFEST"'
  a=$(in_minimo dev "$code") || return 1
  b=$(in_minimo bundle "$code") || return 1
  [[ -n "$a" ]] && diff <(echo "$a") <(echo "$b") >/dev/null
}

test_translations_paired() {
  in_minimo dev '[[ ${#EN_ES[@]} -eq ${#EN_TO[@]} ]] || { echo "EN_ES=${#EN_ES[@]} EN_TO=${#EN_TO[@]}"; exit 1; }'
}

# --- Plantillas ----------------------------------------------------------------------

render_all() {  # $1 modo, $2 acento, $3 botones, $4 tono (opcional) → renderiza todo en $OUT/render-…
  in_minimo dev "
    S_MODO=$1; S_ACENTO=$2; S_BOTONES=$3; S_TONO=${4:-neutro}; S_FONDO=acento; resolve
    dir=\"\$OUT/render-$1-$2-${4:-neutro}\"
    while IFS=\$'\\t' read -r n rel; do write_file \"\$dir/\$rel\" \"\$n\"; done < \"$ROOT/assets/MANIFEST\"
    echo \"\$dir\""
}

check_render() {
  local dir bad=0 f
  dir=$(render_all "$@") || { echo "$dir"; return 1; }
  local n; n=$(find "$dir" -type f | wc -l)
  [[ $n -eq $(wc -l < "$ROOT/assets/MANIFEST") ]] || { echo "solo se generaron $n archivos"; return 1; }
  if grep -rlE '__[A-Z0-9_]+__' "$dir"; then echo "quedan marcadores sin reemplazar"; bad=1; fi
  if command -v jq >/dev/null; then
    while IFS= read -r f; do jq empty "$f" 2>/dev/null || { echo "JSON inválido: $f"; bad=1; }; done < <(find "$dir" -name '*.json')
  fi
  if command -v xmllint >/dev/null; then
    while IFS= read -r f; do xmllint --noout "$f" 2>/dev/null || { echo "XML/SVG inválido: $f"; bad=1; }; done \
      < <(find "$dir" \( -name '*.svg' -o -name '*.xml' -o -name '*.rc' \))
  fi
  while IFS= read -r f; do bash -n "$f" || { echo "sh inválido: $f"; bad=1; }; done < <(find "$dir" -name '*.sh')
  return $bad
}
test_render_dark_gold()     { check_render oscuro dorado color; }
test_render_light_blue()    { check_render claro azul discreto; }
test_render_auto_accent()   { check_render oscuro auto breeze; }
test_render_dark_tone()     { check_render oscuro azul color verde; }
test_render_light_tone()    { check_render claro morado breeze rojo; }

# --- Tono del tema -------------------------------------------------------------------

test_tone_neutral_changes_nothing() {  # «neutro» deja el esquema exactamente como la plantilla
  in_minimo dev '
    S_MODO=oscuro S_TONO=neutro; resolve
    f="$OUT/neutro.colors"; write_file "$f" colors.dark; before=$(cat "$f"); tint_file "$f"
    [[ "$(cat "$f")" == "$before" && $TB == "#2b313c" ]]'
}

test_tone_tints_backgrounds_only() {
  in_minimo dev '
    S_MODO=oscuro S_TONO=azul S_ACENTO=dorado; resolve
    [[ -n "$TONE_H" ]] || { echo "sin parámetros de tono"; exit 1; }
    f="$OUT/azul.colors"; write_file "$f" colors.dark; tint_file "$f"
    k=$(awk "/^\[Colors:Window\]/{w=1} w&&/^BackgroundNormal=/{print; exit}" "$f")
    IFS=, read -r r g b <<<"${k#*=}"
    (( b > r + 8 )) || { echo "el fondo no quedó azulado: $k"; exit 1; }
    grep -qx "ForegroundNormal=228,231,238" "$f" || { echo "cambió el color del texto"; exit 1; }
    sel=$(awk "/^\[Colors:Selection\]/{w=1} w&&/^BackgroundNormal=/{print; exit}" "$f")
    [[ "$sel" == "BackgroundNormal=$ACC" ]] || { echo "cambió la selección: $sel"; exit 1; }
    [[ $TB != "#2b313c" ]] || { echo "la barra de título no se tiñó"; exit 1; }
    k=$(write_file "$OUT/azul.colorscheme" konsole.dark; tint_file "$OUT/azul.colorscheme"
        awk "/^\[Background\]/{w=1; next} w&&/^Color=/{print; exit}" "$OUT/azul.colorscheme")
    [[ "$k" != "Color=37,42,52" ]] || { echo "Konsole no se tiñó"; exit 1; }'
}

test_tone_keeps_lightness() {  # el tinte conserva la luminosidad: el contraste del tema no cambia
  in_minimo dev '
    light() { local r=$((16#${1:1:2})) g=$((16#${1:3:2})) b=$((16#${1:5:2})) mx mn
              mx=$(( r>g ? (r>b?r:b) : (g>b?g:b) )); mn=$(( r<g ? (r<b?r:b) : (g<b?g:b) )); echo $(( mx+mn )); }
    S_MODO=claro S_TONO=verde; resolve
    for c in "#eceff3" "#2b313c" "#808080"; do
      t=$(tint_hex "$c"); d=$(( $(light "$c") - $(light "$t") ))
      (( d >= -3 && d <= 3 )) || { echo "$c → $t cambia la luz"; exit 1; }
    done'
}

test_tone_every_palette_resolves() {
  in_minimo dev '
    for m in oscuro claro; do for i in "${!TONOS[@]}"; do
      S_MODO=$m S_TONO=$(field "${TONOS[$i]}" 1); resolve
      [[ $S_TONO == neutro || -n "$TONE_H" ]] || { echo "sin tono para $m:$S_TONO"; exit 1; }
      [[ "$TB" =~ ^#[0-9a-f]{6}$ ]] || { echo "TB inválido para $m:$S_TONO: $TB"; exit 1; }
    done; done'
}

# --- Monitor del escritorio ----------------------------------------------------------

stats() {  # $1 = modelo de CPU (vacío: sin «model name») → salida de stats.sh con un /proc simulado
  local sys="$WORK/sys-$RANDOM"; mkdir -p "$sys/proc"
  if [[ -n "$1" ]]; then printf 'processor\t: 0\nmodel name\t: %s\n' "$1" > "$sys/proc/cpuinfo"; else : > "$sys/proc/cpuinfo"; fi
  echo "93784.55 187000.10" > "$sys/proc/uptime"
  MINIMO_SYS="$sys" sh "$ROOT/assets/plasma-wallpaper/contents/code/stats.sh" 0 0
}
test_stats_cpu_name() {
  local m want o
  while IFS='|' read -r m want; do
    o=$(stats "$m" | sed -n 's/^CPUNAME //p')
    [[ "$o" == "$want" ]] || { echo "«$m» → «$o», se esperaba «$want»"; return 1; }
  done <<'EOF2'
Intel(R) Core(TM) i5-10300H CPU @ 2.50GHz|Intel Core i5-10300H
11th Gen Intel(R) Core(TM) i7-1165G7 @ 2.80GHz|11th Gen Intel Core i7-1165G7
AMD Ryzen 7 5800H with Radeon Graphics|AMD Ryzen 7 5800H
AMD Ryzen 5 3600 6-Core Processor|AMD Ryzen 5 3600
EOF2
  ! stats "" | grep -q '^CPUNAME' || { echo "sin modelo no debe imprimir CPUNAME"; return 1; }
}
test_stats_uptime() { [[ "$(stats "x" | grep '^UPTIME')" == "UPTIME 93784" ]]; }

test_uptime_widget_wired() {  # la opción «encendido» llega hasta el fondo de pantalla
  in_minimo dev '
    S_WIDGETS=reloj,encendido; S_LADO=izquierda; WALL=""; js=$(wallpaper_js)
    grep -q "writeConfig(\"Uptime\", true)" <<<"$js" || { echo "no se escribe Uptime"; exit 1; }
    has_monitor || { echo "has_monitor no cuenta el tiempo encendido"; exit 1; }
    widgets_text | grep -q "Tiempo encendido"'
  grep -q '"Uptime"' "$ROOT/assets/scripts/fondo-vigia.sh" &&
    grep -q 'name="Uptime"' "$ROOT/assets/plasma-wallpaper/contents/config/main.xml" &&
    grep -q 'cfg_Uptime' "$ROOT/assets/plasma-wallpaper/contents/ui/config.qml"
}

test_sounds_generate() {
  command -v python3 >/dev/null || { echo "sin python3"; return 77; }
  local s
  for s in cristal madera; do
    in_minimo dev "payload sounds.py > \"\$OUT/sounds.py\"; python3 \"\$OUT/sounds.py\" $s \"\$OUT/snd-$s\"" || return 1
    [[ -s "$WORK/snd-$s/stereo/desktop-login.wav" ]] || { echo "no se creó desktop-login.wav ($s)"; return 1; }
  done
}

# --- Estado --------------------------------------------------------------------------

test_state_roundtrip() {
  in_minimo dev '
    S_MODO=claro S_TONO=cian S_ACENTO=verde S_FONDO=morado S_CARPETAS=cian S_DOLPHIN=kde S_ICONO=gato S_GATO=negro
    S_ANIM=ninguna S_WIDGETS=reloj,cpu S_SONIDOS=madera S_MENU=kde S_BOTONES=color S_BARRA=dos
    S_BUSCADOR=kde S_LADO=derecha S_ENTORNOS=si S_ORDEN=ram,cpu S_FUENTE=actual S_FUENTE_TERM=actual
    S_CURSOR=actual S_PROMPT=actual S_RESUMEN=no
    save_state; before=$(cat "$STATE")
    S_MODO=oscuro S_TONO=neutro S_ACENTO=dorado S_FONDO=acento S_ICONO=montana S_BARRA=una
    load_state; save_state
    [[ "$(cat "$STATE")" == "$before" ]] || { diff <(echo "$before") "$STATE"; exit 1; }'
}

test_state_rejects_bad_values() {
  in_minimo dev '
    mkdir -p "$CONF_DIR"; printf "MODO=violeta\nACENTO=\$(rm -rf ~)\nWIDGETS=a;b\n" > "$STATE"
    load_state
    [[ $S_MODO == oscuro && $S_ACENTO == dorado && $S_WIDGETS == reloj ]]'
}

# --- Asistente --------------------------------------------------------------------------

test_wizard_back_returns_to_previous_step() {  # 0 vuelve al paso anterior sin perder lo elegido
  in_minimo dev '
    header() { :; }
    # modo: claro · tono: 0 (vuelve a modo) · modo: oscuro · tono: Enter · acento: 0 (vuelve a modo)
    # modo: Enter · tono: 3 (azul) · acento: 4 · y Enter para todo lo demás
    { printf "%s\n" 2 0 1 "" 0 "" 3 4; for i in $(seq 40); do echo; done; } > "$OUT/answers"
    wizard_steps < "$OUT/answers" >/dev/null 2>&1
    [[ $S_MODO == oscuro && $S_TONO == azul && $S_ACENTO == $(field "${ACCENTS[3]}" 1) ]] \
      || { echo "modo=$S_MODO tono=$S_TONO acento=$S_ACENTO"; exit 1; }'
}

test_wizard_back_from_summary_reopens_last_step() {
  in_minimo dev '
    header() { :; }; STEPS=(modo:F_MODO sonidos:F_SONIDOS)
    printf "%s\n" "" "" "" > "$OUT/a2"
    wizard_steps fin < "$OUT/a2" >/dev/null 2>&1    # empieza en el último paso (sonidos)
    [[ $S_MODO == oscuro ]]'
}

test_widget_order_custom() {
  in_minimo dev '
    header() { :; }; S_WIDGETS=cpu,ram,disco; S_ORDEN=""; ALLOW_BACK=1
    printf "%s\n" 2 "3 1" "" > "$OUT/o"
    step_orden "" < "$OUT/o" >/dev/null 2>&1
    [[ $S_ORDEN == disco,cpu,ram,gpu,encendido,procesos ]] || { echo "S_ORDEN=$S_ORDEN"; exit 1; }
    [[ "$(order_text)" == *Disco*CPU*Memoria* ]] || { echo "texto: $(order_text)"; exit 1; }
    printf "%s\n" 1 > "$OUT/o2"; step_orden "" < "$OUT/o2" >/dev/null 2>&1
    [[ -z $S_ORDEN ]] || { echo "predeterminado no vació S_ORDEN"; exit 1; }
    S_ORDEN=ram,cpu; WALL=""; js=$(wallpaper_js)
    grep -q "writeConfig(\"Order\", \"ram,cpu\")" <<<"$js"'
}

test_cli_bad_order() {
  local o rc; o=$(run_minimo bundle --orden cpu,teclado); rc=$?
  [[ $rc -eq 1 ]] && grep -q 'Valor no válido: teclado' <<<"$o"
}

test_options_are_generic() {  # nada que dependa de una imagen del autor; «Minimo» en vez de «Minimalista»
  in_minimo dev '
    [[ -z "$(find_by_key DOLPHINS imagen)" ]] || { echo "sigue la opción «Como tu imagen»"; exit 1; }
    for a in DOLPHINS MENUS BUSCADORES BOTONES; do
      declare -n arr=$a
      for r in "${arr[@]}"; do [[ "$(field "$r" 2)" != Minimalista ]] || { echo "$a: Minimalista"; exit 1; }; done
    done'
  ! grep -q 'dolphin.imagen' "$ROOT/assets/MANIFEST"
}

test_discreet_buttons_are_icons() {  # «discretos»: íconos sin círculo; «de color»: círculos
  in_minimo dev '
    aurorae_lib() { echo kwin_aurorae; }
    S_BOTONES=discreto; resolve; apply_buttons >/dev/null
    A="$D/aurorae/themes/MinimoCirculos"
    ! grep -q "<circle" "$A/close.svg" "$A/maximize.svg" "$A/minimize.svg" "$A/restore.svg" || { echo "quedan círculos"; exit 1; }
    grep -q "<path" "$A/close.svg" || { echo "sin ícono de cerrar"; exit 1; }
    S_BOTONES=color; resolve; apply_buttons >/dev/null
    grep -q "<circle" "$A/close.svg"'
}

test_entornos_always_visible() {  # con una sola barra también se ven (antes quedaban ocultos)
  in_minimo dev '
    S_ENTORNOS=si
    for b in una dos; do
      S_BARRA=$b; js=$(panels_js)
      grep -q "org.minimo.entornos" <<<"$js" || { echo "$b: sin widget"; exit 1; }
      ! grep -q "writeConfig(\"onlyOpen\", true)" <<<"$js" || { echo "$b: entornos ocultos"; exit 1; }
    done'
}

test_entornos_order() {  # la barra los muestra como Normal, Desarrollador, Juegos, Multimedia
  in_minimo dev '
    keys=$(sed -n "s/^ *local keys=(\(.*\))$/\1/p" "$ROOT/lib/apply/entornos.sh")
    [[ "$keys" == "normal dev juegos multimedia" ]] || { echo "claves: $keys"; exit 1; }
    q=$(payload ent.main.qml)
    grep -qF "orden: [\"normal\", \"dev\", \"juegos\", \"multimedia\"]" <<<"$q" || { echo "el widget no fija el orden"; exit 1; }
    grep -q "model: root.lista" <<<"$q" || { echo "el widget usa el orden alfabético"; exit 1; }'
}

# --- Tipografías -------------------------------------------------------------------------

fake_ttf() { printf '\000\001\000\000' > "$1"; head -c 2000 /dev/zero >> "$1"; }

# muestra de tipografías: TTF falsos (solo la cabecera) y un kdialog que anota lo que recibe
fake_fonts_js='mkdir -p "$D/fonts/Minimo" "$OUT/kd"
    for f in Jost mononoki-Regular; do printf "\000\001\000\000" > "$D/fonts/Minimo/$f.ttf"; head -c 2000 /dev/zero >> "$D/fonts/Minimo/$f.ttf"; done
    echo "#!/bin/sh" > "$OUT/kd/kdialog"
    echo "for a in \"\$FONTCONFIG_FILE\" \"\$@\"; do echo \"\$a\"; done >> \"\${0%/*}/log\"" >> "$OUT/kd/kdialog"; chmod +x "$OUT/kd/kdialog"
    PATH="$OUT/kd:$PATH"'

test_font_preview_window() {  # «Ver cómo se ven» abre una ventana con cada tipografía y la tuya
  in_minimo dev "$fake_fonts_js"'
    DISPLAY=:0; kr() { case "$3" in font) echo "Ubuntu,10,-1";; fixed) echo "Fira Mono,10";; esac; }
    show_preview escritorio; wait
    grep -q "font-family:'"'"'Jost'"'"'" "$OUT/kd/log" || { echo "sin Jost"; exit 1; }
    grep -q "Mantener la actual (Ubuntu)" "$OUT/kd/log" || { echo "sin tu tipografía"; exit 1; }
    grep -q "<dir>$TMPROOT/muestra</dir>" "$TMPROOT/muestra/fonts.conf" || { echo "fontconfig sin la carpeta"; exit 1; }
    : > "$OUT/kd/log"; show_preview terminal; wait
    grep -q "font-family:'"'"'mononoki'"'"'" "$OUT/kd/log" || { echo "sin Mononoki"; exit 1; }
    grep -q "(Fira Mono)" "$OUT/kd/log" || { echo "sin la monoespaciada actual"; exit 1; }'
}

test_font_preview_choice() {  # ver la muestra no elige nada; después se elige con el número
  in_minimo dev '
    unset DISPLAY WAYLAND_DISPLAY
    step_fuente "" < <(printf "3\n2\n") >/dev/null 2>&1
    [[ "$S_FUENTE" == actual ]] || { echo "S_FUENTE=$S_FUENTE"; exit 1; }
    S_FUENTE_TERM=mononoki; S_PROMPT=minimo; S_RESUMEN=si
    step_terminal "" < <(printf "3\n2\n\n\n") >/dev/null 2>&1
    [[ "$S_FUENTE_TERM" == actual ]] || { echo "S_FUENTE_TERM=$S_FUENTE_TERM"; exit 1; }'
  ! run_minimo dev --tipografia ver --si >/dev/null 2>&1 || { echo "--tipografia ver aceptado"; return 1; }
}

test_font_preview_page() {  # sin kdialog: página para el navegador con las fuentes incrustadas
  in_minimo dev "$fake_fonts_js"'
    preview_page escritorio "$OUT/m.html"
    grep -q "@font-face{font-family:\"Jost\";src:url(data:font/ttf;base64," "$OUT/m.html" || { echo "sin Jost incrustada"; exit 1; }
    ! grep -q "<qt>" "$OUT/m.html" || { echo "quedó <qt>"; exit 1; }'
}

test_font_sample_reused() {  # si Jost se bajó para la muestra, la instalación usa esa copia
  in_minimo dev '
    mkdir -p "$TMPROOT/muestra"; F="$TMPROOT/muestra/Jost.ttf"
    printf "\000\001\000\000" > "$F"; head -c 60000 /dev/zero >> "$F"
    fetch() { echo "fetch $1" >> "$OUT/fetch.log"; return 1; }
    S_FUENTE=minimo S_FUENTE_TERM=actual S_CARPETAS=actual apply_downloads >/dev/null 2>&1
    cmp -s "$F" "$D/fonts/Minimo/Jost.ttf" || { echo "no se copió"; exit 1; }
    ! grep -q jost "$OUT/fetch.log" 2>/dev/null || { echo "se volvió a bajar"; exit 1; }'
}

test_mononoki_from_local_zip() {  # usa el Mononoki.zip que esté junto a minimo.sh
  command -v python3 >/dev/null || command -v unzip >/dev/null || { echo "sin unzip ni python3"; return 77; }
  local src="$WORK/mono-src"; mkdir -p "$src/zip/mononoki"
  fake_ttf "$src/zip/mononoki/mononoki-Regular.ttf"; fake_ttf "$src/zip/mononoki/mononoki-Bold.ttf"
  echo "otf" > "$src/zip/mononoki/mononoki-Regular.otf"
  (cd "$src/zip" && python3 -I -m zipfile -c "$src/Mononoki.zip" mononoki) || return 1
  in_minimo dev "
    MINIMO_ROOT=\"$src\"; fetch() { echo \"no debería descargar\" >&2; return 1; }
    install_mononoki >/dev/null
    is_ttf \"\$D/fonts/Minimo/mononoki-Regular.ttf\" && [[ -f \"\$D/fonts/Minimo/mononoki-Bold.ttf\" ]] \
      && [[ ! -e \"\$D/fonts/Minimo/mononoki-Regular.otf\" ]] && [[ \"\$(mononoki_family)\" == mononoki ]]"
}

test_mononoki_nerd_font_zip() {  # un Mononoki.zip de Nerd Fonts: solo se instala la variante Mono
  command -v python3 >/dev/null || command -v unzip >/dev/null || { echo "sin unzip ni python3"; return 77; }
  local src="$WORK/nerd-src" f; mkdir -p "$src/zip"
  for f in MononokiNerdFont MononokiNerdFontMono MononokiNerdFontPropo; do fake_ttf "$src/zip/$f-Regular.ttf"; done
  echo "licencia" > "$src/zip/LICENSE.txt"
  (cd "$src/zip" && python3 -I -m zipfile -c "$src/Mononoki.zip" .) || return 1
  in_minimo dev "
    MINIMO_ROOT=\"$src\"; fetch() { echo \"no debería descargar\" >&2; return 1; }
    install_mononoki >/dev/null
    F=\"\$D/fonts/Minimo\"
    is_ttf \"\$F/MononokiNerdFontMono-Regular.ttf\" || { echo \"sin la variante Mono\"; exit 1; }
    [[ ! -e \"\$F/MononokiNerdFont-Regular.ttf\" && ! -e \"\$F/MononokiNerdFontPropo-Regular.ttf\" ]] || { echo \"variantes de más\"; exit 1; }
    [[ \"\$(mononoki_family)\" == \"Mononoki Nerd Font Mono\" ]]"
}

test_mononoki_downloads_when_zip_lacks_it() {  # un zip sin Mononoki dentro: se descarga la oficial
  command -v python3 >/dev/null || command -v unzip >/dev/null || { echo "sin unzip ni python3"; return 77; }
  local src="$WORK/otro-src"; mkdir -p "$src/zip/off/mononoki"
  fake_ttf "$src/zip/OtraFuente-Regular.ttf"
  (cd "$src/zip" && python3 -I -m zipfile -c "$src/Mononoki.zip" OtraFuente-Regular.ttf) || return 1
  fake_ttf "$src/zip/off/mononoki/mononoki-Regular.ttf"
  (cd "$src/zip/off" && python3 -I -m zipfile -c "$src/oficial.zip" mononoki) || return 1
  in_minimo dev "
    MINIMO_ROOT=\"$src\"; fetch() { cp \"$src/oficial.zip\" \"\$2\"; }
    install_mononoki >/dev/null
    [[ \"\$(mononoki_family)\" == mononoki && ! -e \"\$D/fonts/Minimo/OtraFuente-Regular.ttf\" ]]"
}

test_konsole_font_choices() {
  in_minimo dev '
    resolve; P="$D/konsole/Minimo.profile"; mkdir -p "$D/konsole" "$D/fonts/Minimo" "$BACKUP_DIR"
    write_file "$P" konsole.profile
    S_FUENTE_TERM=mononoki; fake() { printf "\000\001\000\000xxxx" > "$1"; }; fake "$D/fonts/Minimo/mononoki-Regular.ttf"
    konsole_font
    [[ "$(ini_get "$P" Appearance Font)" == mononoki,11* ]] || { echo "sin Mononoki"; cat "$P"; exit 1; }
    printf "[Desktop Entry]\nDefaultProfile=Mio.profile\n" > "$BACKUP_DIR/konsolerc"
    printf "[Appearance]\nFont=Hack,12,-1,5,400,0,0,0,0,0,0,0,0,0,0,1\n" > "$D/konsole/Mio.profile"
    S_FUENTE_TERM=actual; konsole_font
    [[ "$(ini_get "$P" Appearance Font)" == Hack,12* ]] || { echo "no recuperó tu tipografía"; cat "$P"; exit 1; }
    [[ $(grep -c "^Font=" "$P") -eq 1 ]] || { echo "Font repetida"; exit 1; }
    rm "$D/fonts/Minimo/mononoki-Regular.ttf"; fake "$D/fonts/Minimo/MononokiNerdFontMono-Regular.ttf"
    S_FUENTE_TERM=mononoki; konsole_font
    [[ "$(ini_get "$P" Appearance Font)" == "Mononoki Nerd Font Mono,11"* ]] || { echo "sin la Nerd Font"; cat "$P"; exit 1; }'
}

test_desktop_font_keep_current() {  # «Mantener la actual» devuelve tus tipografías si Minimo había puesto Jost
  in_minimo dev '
    mkdir -p "$BACKUP_DIR"; printf "[General]\nfont=Noto Sans,10\n" > "$BACKUP_DIR/kdeglobals"
    kr() { echo "Jost,10,-1"; }; kw() { echo "kw $*" >> "$OUT/fonts.log"; }; kdel() { echo "kdel $*" >> "$OUT/fonts.log"; }
    : > "$OUT/fonts.log"; restore_desktop_fonts
    grep -qx "kw kdeglobals General font Noto Sans,10" "$OUT/fonts.log" &&
      grep -qx "kdel kdeglobals General menuFont" "$OUT/fonts.log" &&
      grep -qx "kdel kdeglobals WM activeFont" "$OUT/fonts.log"'
}

# --- Cursor ------------------------------------------------------------------------------

test_reconfig_numbers_match_summary() {  # el número de la lista lleva a esa opción
  in_minimo dev '
    header() { :; }; INTERACTIVE=1; save_state
    printf "%s\n" 6 2 0 > "$OUT/rc"
    flow_reconfig < "$OUT/rc" > "$OUT/rc.out" 2>&1
    [[ $S_CURSOR == actual ]] || { echo "cursor=$S_CURSOR"; exit 1; }
    summary_lines 1 | grep -E "^ +6 +Cursor" >/dev/null || { summary_lines 1; exit 1; }
    summary_lines 1 | grep -E "^ +16 +Terminal" >/dev/null'
}

test_cursor_choices() {  # «Mantener el actual» no toca el cursor; Breeze se aplica
  in_minimo dev '
    plasma-apply-cursortheme() { echo "$1" >> "$OUT/cursor.log"; }; : > "$OUT/cursor.log"
    S_CURSOR=actual; resolve; apply_cursor
    [[ ! -s "$OUT/cursor.log" ]] || { echo "cambió el cursor"; exit 1; }
    S_CURSOR=breeze; resolve; apply_cursor
    grep -qx breeze_cursors "$OUT/cursor.log"'
}

test_cli_bad_cursor() {
  local o rc; o=$(run_minimo bundle --cursor neon); rc=$?
  [[ $rc -eq 1 ]] && grep -q 'Valor no válido: neon' <<<"$o"
}

# --- Terminal: prompt y resumen ------------------------------------------------------------

test_terminal_fastfetch_config() {  # JSON válido, caja alineada y el acento como marcador
  command -v python3 >/dev/null || { echo "sin python3"; return 77; }
  in_minimo dev '
    for ic in 1 0; do fastfetch_template $ic > "$OUT/ff$ic.in"; done
    UI=en; fastfetch_template 1 > "$OUT/ffen.in"' || return 1
  python3 - "$WORK" <<'PYEOF'
import json, sys
for n in ("ff1", "ff0", "ffen"):
    t = open(f"{sys.argv[1]}/{n}.in").read()
    assert t.startswith("// acc __ACC__\n"), n
    assert all(ord(c) < 128 for c in t), f"{n}: no es ASCII"
    j = json.loads("\n".join(l for l in t.splitlines() if not l.startswith("//")).replace("__ACC__", "1;2;3"))
    mods = [m for m in j["modules"] if isinstance(m, dict)]
    keys = [m["key"] for m in mods if "key" in m]
    boxes = [m["format"].split("}", 1)[1] for m in mods if m["type"] == "custom"]
    assert len(keys) == 12 and len(boxes) == 3, (n, len(keys), len(boxes))
    widths = {len(k) for k in keys} | {len(b) for b in boxes}
    assert len(widths) == 1, (n, widths)
    assert all(k.startswith("\u2502 ") and k.endswith(" \u2502") for k in keys), n
    assert j["modules"][-1] == {"type": "colors", "symbol": "circle"}, n
    assert j["display"]["color"]["keys"] == "38;2;1;2;3", n
    if n == "ff0": assert all(k[2] == "\u2022" for k in keys), n
    if n == "ffen": assert any("Uptime" in k for k in keys), n
PYEOF
}

test_terminal_bashrc_block() {  # el bloque de ~/.bashrc se agrega una vez y se quita sin tocar lo tuyo
  in_minimo dev '
    install_fastfetch() { :; }
    printf "alias ll=\"ls -l\"\nexport EDITOR=nano" > "$HOME/.bashrc"; cp "$HOME/.bashrc" "$OUT/bashrc.orig"
    S_PROMPT=minimo S_RESUMEN=si; resolve; apply_terminal >/dev/null; apply_terminal >/dev/null
    [[ $(grep -cxF "$BASHRC_BEGIN" "$HOME/.bashrc") == 1 ]] || { cat "$HOME/.bashrc"; exit 1; }
    bash -n "$TERM_DIR/terminal.sh" && [[ -s "$TERM_DIR/fastfetch.plantilla" ]] || exit 1
    cmp -s "$BACKUP_DIR/bashrc" "$OUT/bashrc.orig" || { echo "sin copia de .bashrc"; exit 1; }
    S_RESUMEN=no; apply_terminal >/dev/null
    [[ -f "$TERM_DIR/terminal.sh" && ! -e "$TERM_DIR/fastfetch.plantilla" ]] || { echo "resumen no se quitó"; exit 1; }
    S_PROMPT=actual; apply_terminal >/dev/null
    [[ ! -e "$TERM_DIR/terminal.sh" ]] || { echo "quedó terminal.sh"; exit 1; }
    diff <(cat "$OUT/bashrc.orig"; echo) "$HOME/.bashrc" || exit 1
    S_PROMPT=minimo; apply_terminal >/dev/null; remove_minimo_files
    ! grep -qF "minimo" "$HOME/.bashrc" || { echo "desinstalar dejó el bloque"; exit 1; }'
}

term_shell() {  # $1 = carpeta con terminal.sh, $2 = código · bash interactiva limpia
  env -i HOME="$WORK/home-term" PATH="$WORK/bin-ff:/usr/bin:/bin" TERM=xterm-256color LANG=C.UTF-8 \
    KONSOLE_VERSION="${KV:-}" MINIMO_RESUMEN_VISTO="${MRV:-}" OUT="$WORK" bash --norc --noprofile -i -c ". \"$1/terminal.sh\"; $2; true" 2>/dev/null </dev/null
}

test_terminal_prompt() {  # usuario y máquina con el acento de Plasma; el signo se pone rojo tras un error
  local dir
  dir=$(in_minimo dev 'S_PROMPT=minimo S_RESUMEN=no; resolve; mkdir -p "$TERM_DIR"; terminal_bashrc > "$TERM_DIR/terminal.sh"; echo "$TERM_DIR"') || return 1
  mkdir -p "$WORK/home-term/.config"
  printf '[General]\nAccentColor=10,20,30\n' > "$WORK/home-term/.config/kdeglobals"
  local ok bad
  ok=$(term_shell "$dir" 'true; __minimo_ps1; printf "%s" "$PS1"')
  bad=$(term_shell "$dir" 'false; __minimo_ps1; printf "%s" "$PS1"')
  [[ "$ok" == *'1;38;2;10;20;30m\]\u'* && "$ok" == *'@\h'* && "$ok" == *'\w\n\[\e[38;2;10;20;30m\]'* ]] || { echo "ok: $ok"; return 1; }
  [[ "$bad" == *'\w\n\[\e[31m\]'* ]] || { echo "error: $bad"; return 1; }
  [[ "$(term_shell "$dir" 'printf "%s" "$PROMPT_COMMAND"')" == __minimo_ps1 ]]
}

test_terminal_resumen_only_in_konsole() {  # fastfetch con la config de Minimo, solo en Konsole y una vez
  local dir
  dir=$(in_minimo dev 'S_PROMPT=actual S_RESUMEN=si; install_fastfetch() { :; }; resolve; apply_terminal >/dev/null; echo "$TERM_DIR"') || return 1
  mkdir -p "$WORK/bin-ff" "$WORK/home-term/.config"; ln -sf "$(command -v bash)" "$WORK/bin-ff/konsole"
  printf '#!/bin/sh\necho "$@" >> "$OUT/ff.log"\n' > "$WORK/bin-ff/fastfetch"; chmod +x "$WORK/bin-ff/fastfetch"
  printf '[General]\nAccentColor=200,100,50\n' > "$WORK/home-term/.config/kdeglobals"
  : > "$WORK/ff.log"
  KV=240401 term_shell "$dir" ':'                                        # padre: no es Konsole
  [[ ! -s "$WORK/ff.log" ]] || { echo "se mostró fuera de Konsole"; return 1; }
  KV=240401 "$WORK/bin-ff/konsole" -c "$(declare -f term_shell); WORK=\"$WORK\" KV=240401 term_shell \"$dir\" ':'; true"
  [[ "$(cat "$WORK/ff.log")" == "-c $dir/fastfetch.jsonc" ]] || { echo "log: $(cat "$WORK/ff.log")"; return 1; }
  grep -q '"keys": "38;2;200;100;50"' "$dir/fastfetch.jsonc" || { head -5 "$dir/fastfetch.jsonc"; return 1; }
  : > "$WORK/ff.log"
  "$WORK/bin-ff/konsole" -c "$(declare -f term_shell); WORK=\"$WORK\" KV=240401 MRV=1 term_shell \"$dir\" ':'; true"
  [[ ! -s "$WORK/ff.log" ]] || { echo "se repitió"; return 1; }
  KV=""; term_shell "$dir" ':'; [[ ! -s "$WORK/ff.log" ]]
}

test_cli_terminal_options() {
  local o rc; o=$(run_minimo bundle --prompt raro); rc=$?
  [[ $rc -eq 1 ]] && grep -q 'Valor no válido: raro' <<<"$o" && run_minimo bundle --help | grep -q -- '--resumen si'
}

# --- Bloqueo de una sola ejecución --------------------------------------------------------

test_lock_not_kept_by_background_dolphin() {  # Dolphin precargado no puede quedarse con el bloqueo
  if ! command -v flock >/dev/null || ! command -v setsid >/dev/null; then echo "sin flock o setsid"; return 77; fi
  local stubs="$WORK/bin-lock" home="$WORK/home-lock" tag="minimo-test-dolphin-$$" rc=0
  mkdir -p "$stubs" "$home"; cp "$STUBS"/* "$stubs/"
  printf '#!/bin/bash\nexec -a %s sleep 30\n' "$tag" > "$stubs/dolphin"
  printf '#!/bin/sh\nexit 1\n' > "$stubs/pgrep"
  chmod +x "$stubs/dolphin" "$stubs/pgrep"
  env -i HOME="$home" PATH="$stubs:/usr/bin:/bin" MINIMO_LANG=es TMPDIR="$WORK" MINIMO_SOURCE_ONLY=1 \
    bash -c "source \"$ROOT/minimo.sh\"; dolphin_fast true" </dev/null >/dev/null 2>&1
  sleep 0.3
  pgrep -f "$tag" >/dev/null || { echo "el Dolphin simulado no quedó en segundo plano"; rc=1; }
  flock -n "$home/.cache/minimo.lock" true || { echo "el bloqueo sigue tomado tras salir Minimo"; rc=1; }
  pkill -f "$tag" 2>/dev/null || true
  return $rc
}

test_background_spawns_close_lock() {  # todo lo que queda corriendo se lanza sin el descriptor 9
  local bad
  bad=$(grep -rnE '(setsid|kstart|&\))' "$ROOT/lib" | grep -v '9>&-' | grep -v '^[^:]*:[0-9]*: *#')
  [[ -z "$bad" ]] || { echo "$bad"; return 1; }
}

# --- Línea de comandos ---------------------------------------------------------------

test_cli_help_es()  { local o; o=$(run_minimo bundle --help) && grep -q 'tema minimalista' <<<"$o"; }
test_cli_help_en()  { local o; o=$(MINIMO_LANG=en run_minimo bundle --help) && grep -q 'minimal theme' <<<"$o"; }
test_cli_no_tty_shows_help() { run_minimo bundle | grep -q -- '--reconfigurar'; }
test_cli_bad_value() {
  local o rc; o=$(run_minimo bundle --acento fucsia); rc=$?
  [[ $rc -eq 1 ]] && grep -q 'Valor no válido: fucsia' <<<"$o"
}
test_cli_bad_tone() {
  local o rc; o=$(run_minimo bundle --tono fucsia); rc=$?
  [[ $rc -eq 1 ]] && grep -q 'Valor no válido: fucsia' <<<"$o"
}
test_cli_help_mentions_new_options() {
  local o; o=$(run_minimo bundle --help) && grep -q -- '--tono' <<<"$o" && grep -q 'encendido' <<<"$o"
}
test_cli_unknown_option() {
  local o rc; o=$(run_minimo bundle --nada); rc=$?
  [[ $rc -eq 1 ]] && grep -q 'Opción desconocida' <<<"$o"
}
test_cli_needs_plasma() {  # sin plasmashell respondiendo, instalar no cambia nada
  local stubs="$WORK/bin-noplasma" home="$WORK/home-np" o rc
  mkdir -p "$stubs" "$home"; cp "$STUBS"/* "$stubs/"
  printf '#!/bin/sh\nexit 1\n' > "$stubs/qdbus6"
  o=$(env -i HOME="$home" PATH="$stubs:/usr/bin:/bin" MINIMO_LANG=es TMPDIR="$WORK" bash "$BUNDLE" --si </dev/null); rc=$?
  [[ $rc -eq 1 ]] && grep -q 'No encuentro Plasma' <<<"$o" && [[ ! -e "$home/.config/minimo" ]]
}
test_dev_matches_bundle_help() { diff <(run_minimo dev --help) <(run_minimo bundle --help); }

# --- Ejecutar ------------------------------------------------------------------------
echo "Minimo · pruebas"
while read -r fn; do t "${fn#test_}" "$fn"; done < <(declare -F | awk '{print $3}' | grep '^test_')
echo
printf '%d correctas, %d fallidas, %d omitidas\n' "$PASS" "$FAIL" "$SKIP"
[[ $FAIL -eq 0 ]] || { printf '  falló: %s\n' "${FAILED[@]}"; exit 1; }
