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
  # el gato es un SVG (icon-gato.svg); cada imagen del menú, su PNG (menu-<clave>.png)
  local k
  grep -q "^icon-gato.svg	" "$ROOT/assets/MANIFEST" || { echo "falta icon-gato.svg"; ok=1; }
  while read -r k; do
    [[ "$k" == distro || "$k" == gato ]] && continue
    grep -q "^menu-$k.png	icons/menu/$k.png$" "$ROOT/assets/MANIFEST" || { echo "falta menu-$k.png"; ok=1; }
  done < <(in_minimo dev 'for x in "${LAUNCHERS[@]}"; do echo "${x%%|*}"; done')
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

# --- Vigilante del fondo (fondo-vigia.sh) ---------------------------------------------

# Prepara un HOME con Minimo instalado y un qdbus6 que ejecuta el script de Plasma en un
# QJSEngine con escritorios simulados (FV_DESKS, JSON). Deja «id<TAB>tipo<TAB>Image» de cada
# escritorio en $WORK/fv-result y lo que el script imprime en la salida de qdbus6.
fv_setup() {
  python3 -I -c 'import PyQt6.QtQml' 2>/dev/null || { echo "sin PyQt6 (QJSEngine)"; return 77; }
  FV_HOME="$WORK/home-fv"; FV_BIN="$WORK/bin-fv"
  rm -rf "$FV_HOME" "$FV_BIN"; mkdir -p "$FV_HOME/.config" "$FV_HOME/.local/share/plasma/wallpapers/org.minimo.fondo" "$FV_BIN"
  cat > "$WORK/fv-harness.py" <<'EOF'
import json, os, sys
from PyQt6.QtCore import QCoreApplication
from PyQt6.QtQml import QJSEngine
app = QCoreApplication([])
mock = r"""
var __out = [];
function print(s) { __out.push(String(s)); }
function currentActivity() { return __CUR; }
function panels() { return [{ screen: 0, widgets: function (n) { return n == "org.kde.plasma.icontasks" ? [1] : []; } }]; }
function Desk(o) { this.id = o.id; this.wallpaperPlugin = o.plugin; this.screen = o.screen; this.cfg = o.cfg; this.currentConfigGroup = []; }
Desk.prototype.readConfig = function (k, d) { var g = this.cfg[this.currentConfigGroup.join("/")] || {}; return g.hasOwnProperty(k) ? g[k] : d; };
Desk.prototype.writeConfig = function (k, v) { var n = this.currentConfigGroup.join("/"); (this.cfg[n] = this.cfg[n] || {})[k] = v; };
var __desks = JSON.parse(__DESKS).map(function (o) { return new Desk(o); });
function desktops() { return __desks; }
"""
e = QJSEngine()
e.globalObject().setProperty("__DESKS", os.environ["FV_DESKS"])
e.globalObject().setProperty("__CUR", os.environ["FV_CUR"])
r = e.evaluate(mock + "\n" + sys.argv[1])
if r.isError():
    print("error JS:", r.toString(), file=sys.stderr); sys.exit(1)
desks = json.loads(e.evaluate('JSON.stringify(__desks)').toString())
with open(os.environ["FV_RESULT"], "w") as f:
    for d in desks:
        img = d["cfg"].get("Wallpaper/org.minimo.fondo/General", {}).get("Image", "")
        f.write("%s\t%s\t%s\n" % (d["id"], d["wallpaperPlugin"], img))
print("\n".join(e.evaluate('__out.join("\\n")').toString().split("\n")))
EOF
  printf '#!/bin/sh\necho called >> "%s/fv-called"\nexec python3 -I "%s/fv-harness.py" "$4"\n' "$WORK" "$WORK" > "$FV_BIN/qdbus6"
  chmod +x "$FV_BIN/qdbus6"
  rm -f "$WORK/fv-called" "$WORK/fv-result"
}
fv_run() {  # $1 = escritorios (JSON), $2 = entorno actual
  env -i HOME="$FV_HOME" PATH="$FV_BIN:/usr/bin:/bin" FV_DESKS="$1" FV_CUR="$2" FV_RESULT="$WORK/fv-result" \
    sh "$ROOT/assets/scripts/fondo-vigia.sh"
}
fv_appletsrc() {  # escritorios Minimo: «id pantalla imagen» por argumento
  local a id s img
  for a in "$@"; do
    read -r id s img <<<"$a"
    printf '[Containments][%s]\nactivityId=x\nlastScreen=%s\nlocation=0\nplugin=org.kde.plasma.folder\nwallpaperplugin=org.minimo.fondo\n\n' "$id" "$s"
    printf '[Containments][%s][Wallpaper][org.minimo.fondo][General]\nImage=%s\n\n' "$id" "$img"
  done > "$FV_HOME/.config/plasma-org.kde.plasma.desktop-appletsrc"
}
fv_desk() {  # id entorno pantalla(-1 si no está a la vista) lastScreen tipo imagen
  printf '{"id":"%s","plugin":"%s","screen":%s,"cfg":{"":{"activityId":"%s","lastScreen":"%s"},"Wallpaper/%s/General":{"Image":"%s"}}}' \
    "$1" "$5" "$3" "$2" "$4" "$5" "$6"
}

test_fondo_vigia_nothing_to_do() {  # todos los entornos con el mismo fondo: ni siquiera llama a Plasma
  fv_setup || return
  fv_appletsrc "1 0 /img/a.jpg" "2 0 /img/a.jpg" "3 1 /img/b.jpg"
  fv_run "[]" A
  [[ ! -e "$WORK/fv-called" ]] || { echo "llamó a Plasma sin nada que hacer"; return 1; }
}

test_fondo_vigia_syncs_entornos() {  # el fondo nuevo de un entorno pasa a los demás, pantalla por pantalla
  fv_setup || return
  local st="$FV_HOME/.local/state/minimo/fondo-sincronizado" desks want
  mkdir -p "${st%/*}"; printf '0\t/img/viejo.jpg\n' > "$st"
  fv_appletsrc "1 0 /img/nuevo.jpg" "2 0 /img/viejo.jpg" "3 1 /img/m2.jpg" "4 1 /img/otro.jpg"
  # 1 y 3: entorno A (el actual), pantallas 0 y 1 · 2 y 4: entorno B, fuera de la vista
  # 5: entorno C recién creado, con el fondo «Imagen» por defecto de Plasma
  desks="[$(fv_desk 1 A 0 0 org.minimo.fondo /img/nuevo.jpg),$(fv_desk 2 B -1 0 org.minimo.fondo /img/viejo.jpg),"
  desks+="$(fv_desk 3 A 1 1 org.minimo.fondo /img/m2.jpg),$(fv_desk 4 B -1 1 org.minimo.fondo /img/otro.jpg),"
  desks+="$(fv_desk 5 C -1 0 org.kde.image /usr/share/wallpapers/Next/contents/images/1920x1080.png)]"
  fv_run "$desks" A || return 1
  want=$'1\torg.minimo.fondo\t/img/nuevo.jpg\n2\torg.minimo.fondo\t/img/nuevo.jpg\n3\torg.minimo.fondo\t/img/m2.jpg\n4\torg.minimo.fondo\t/img/m2.jpg\n5\torg.minimo.fondo\t/img/nuevo.jpg'
  diff <(echo "$want") "$WORK/fv-result" || return 1
  diff <(printf '0\t/img/nuevo.jpg\n1\t/img/m2.jpg\n') "$st" || { echo "estado mal guardado"; return 1; }

  # después cambias el fondo estando en el entorno B: ahora manda B, aunque no sea el actual
  fv_appletsrc "1 0 /img/nuevo.jpg" "2 0 /img/de-b.jpg"
  desks="[$(fv_desk 1 A 0 0 org.minimo.fondo /img/nuevo.jpg),$(fv_desk 2 B -1 0 org.minimo.fondo /img/de-b.jpg)]"
  fv_run "$desks" A || return 1
  diff <(printf '1\torg.minimo.fondo\t/img/de-b.jpg\n2\torg.minimo.fondo\t/img/de-b.jpg\n') "$WORK/fv-result" || return 1
  grep -qx $'0\t/img/de-b.jpg' "$st" || { echo "estado no actualizado"; return 1; }
}

test_fondo_vigia_off_removes_state() {  # al quitar el vigilante también se borra lo que recordaba
  in_minimo dev '
    st="$HOME/.local/state/minimo/fondo-sincronizado"; mkdir -p "${st%/*}"; echo x > "$st"
    fondo_vigia false
    [[ ! -e "$st" ]] || { echo "quedó fondo-sincronizado"; exit 1; }'
}

# --- Estado --------------------------------------------------------------------------

test_state_roundtrip() {
  in_minimo dev '
    S_MODO=claro S_TONO=cian S_ACENTO=verde S_FONDO=morado S_CARPETAS=cian S_DOLPHIN=kde S_ICONO=gato S_GATO=negro
    S_ANIM=ninguna S_WIDGETS=reloj,cpu S_SONIDOS=madera S_MENU=kde S_BOTONES=color S_BARRA=dos
    S_BUSCADOR=kde S_LADO=derecha S_ENTORNOS=si S_ORDEN=ram,cpu S_FUENTE=actual S_FUENTE_TERM=actual
    S_CURSOR=actual S_PROMPT=actual S_RESUMEN=no
    save_state; before=$(cat "$STATE")
    S_MODO=oscuro S_TONO=neutro S_ACENTO=dorado S_FONDO=acento S_ICONO=arch S_BARRA=una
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
    MINIMO_ROOT=\"$src\"; fetch() { cp \"$src/oficial.zip\" \"\$2\"; }; DESCARGAS[mononoki]=\"x \$(sha256_de \"$src/oficial.zip\")\"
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

test_reconfig_sections_current_and_changed() {  # secciones, valor actual, «• cambiado» y salir con cambios pendientes
  in_minimo dev '
    header() { :; }; INTERACTIVE=1; save_state
    o=$(summary_lines 1 | sed "s/\x1b\[[0-9;]*m//g")
    [[ "$(grep -E "^   [A-Z]" <<<"$o" | tr -d " " | tr "\n" ,)" == "Apariencia,Ventanas,Escritorio,Sistema," ]] || { echo "$o"; exit 1; }
    [[ "$(grep -oE "^ +[0-9]+ " <<<"$o" | tr -d " " | tr "\n" ,)" == "$(seq -s, 1 19)," ]] || { echo "numeración: $o"; exit 1; }
    grep -E "^ +8  Cursor \.+ Breeze$" <<<"$o" >/dev/null || { echo "sin valor actual: $o"; exit 1; }
    ! grep -q "cambiado" <<<"$o" || { echo "marcado sin cambios"; exit 1; }
    # cambia el cursor; 0 pregunta, «n» se queda, 0 y «s» sale
    printf "%s\n" 8 2 0 n 0 s > "$OUT/rc-$$"
    flow_reconfig < "$OUT/rc-$$" > "$OUT/rc-$$.out" 2>&1; r=$(sed "s/\x1b\[[0-9;]*m//g" "$OUT/rc-$$.out")
    [[ $S_CURSOR == actual ]] || { echo "cursor=$S_CURSOR"; exit 1; }
    grep -E "^ +8  Cursor \.+ Mantener el actual  • cambiado$" <<<"$r" >/dev/null || { echo "sin marca: $r"; exit 1; }
    [[ $(grep -c "• cambiado" <<<"$r") -eq 2 ]] || { echo "marcas de más"; exit 1; }   # una por cada vez que se mostró la lista
    grep -q "◂ actual" <<<"$r" && grep -q "Aplicar       1 cambio" <<<"$r" || { echo "$r"; exit 1; }
    [[ $(grep -c "¿Salir sin aplicar 1 cambio(s)?" <<<"$r") -eq 2 ]] || { echo "sin confirmación: $r"; exit 1; }
    [[ ${#ORIG_VALS[@]} -eq 0 && -z "${STEP_INFO:-}" ]] || { echo "quedó estado de Reconfigurar"; exit 1; }
    # sin cambios, 0 sale sin preguntar
    printf "0\n" | flow_reconfig > "$OUT/rc-$$.out" 2>&1
    ! grep -q "¿Salir" "$OUT/rc-$$.out" && grep -q "sin cambios todavía" "$OUT/rc-$$.out" || { cat "$OUT/rc-$$.out"; exit 1; }'
}

test_reconfig_fits_80_columns() {  # la lista cabe en 80 columnas, en español y en inglés
  for lang in es en; do
    MINIMO_LANG=$lang in_minimo dev '
      header() { :; }; INTERACTIVE=1; S_TEMA=orchis; S_BORDES="#5e81ac"; S_ICONO=gato; save_state
      printf "0\n" | flow_reconfig > "$OUT/w-$$" 2>&1
      while IFS= read -r l; do
        l=$(sed "s/\x1b\[[0-9;]*m//g" <<<"$l")
        (( $(ancho "$l") <= 80 )) || { echo "'"$lang"': $(ancho "$l") columnas: $l"; exit 1; }
      done < "$OUT/w-$$"' || return 1
  done
}

test_wizard_progress_sections_and_recommended() {  # «Paso X de N · Sección», una explicación por paso y la recomendada
  in_minimo dev '
    header() { [[ -n "${STEP_INFO:-}" ]] && echo "INFO $STEP_INFO"; return 0; }; efecto_bordes() { return 0; }
    for f in F_MODO F_ACENTO F_FONDO F_CARPETAS F_CURSOR F_DOLPHIN F_BARRA F_ENTORNOS F_ICONO F_MENU F_BUSCADOR F_ANIM \
             F_WIDGETS F_FUENTE F_TERMINAL F_SONIDOS; do printf -v "$f" 1; done
    o=$(printf "\n\n\n" | wizard_steps 2>&1 | sed "s/\x1b\[[0-9;]*m//g")
    grep -q "INFO Paso 5 de 19 · Apariencia" <<<"$o" && grep -q "INFO Paso 6 de 19 · Ventanas" <<<"$o" \
      && grep -q "INFO Paso 7 de 19 · Ventanas" <<<"$o" || { echo "$o"; exit 1; }
    grep -E "Minimo .*\(recomendado\)$" <<<"$o" >/dev/null || { echo "tema sin recomendado: $o"; exit 1; }
    ! grep -q "◂ actual" <<<"$o" || { echo "«actual» al instalar"; exit 1; }
    [[ -z "${STEP_INFO:-}" ]] || { echo "quedó el paso"; exit 1; }
    o=$(header() { :; }; pick ACCENTS acento "Color de acento" "" verde < <(echo) | sed "s/\x1b\[[0-9;]*m//g")
    grep -E "Dorado · recomendado$" <<<"$o" >/dev/null || { echo "$o"; exit 1; }
    MINIMO_LANG=en UI=en; o=$(printf "\n" | wizard_steps 2>&1)
    grep -q "INFO Step 5 of 19 · Appearance" <<<"$o" || { echo "$o"; exit 1; }
    # cada paso dice en una línea para qué sirve
    ! grep -nE "pick +[A-Z_]+ +[a-z]+ +\"\\\$1[^\"]*\" +\"\"" "$ROOT/lib/wizard.sh" || exit 1
    # las secciones, los nombres del resumen y los pasos van a la par
    [[ ${SECCIONES[-1]%%|*} -eq ${#STEPS[@]} && ${#ITEM_VARS[@]} -eq $(( ${#STEPS[@]} + 1 )) \
       && ${#SUMMARY_LABELS[@]} -eq $(( ${#STEPS[@]} + 1 )) ]] || { echo "tablas desparejas"; exit 1; }'
}

# --- Cursor ------------------------------------------------------------------------------

test_reconfig_numbers_match_summary() {  # el número de la lista lleva a esa opción
  in_minimo dev '
    header() { :; }; INTERACTIVE=1; save_state
    printf "%s\n" 8 2 0 > "$OUT/rc"
    flow_reconfig < "$OUT/rc" > "$OUT/rc.out" 2>&1
    [[ $S_CURSOR == actual ]] || { echo "cursor=$S_CURSOR"; exit 1; }
    summary_lines 1 | grep -E "^ +8 +Cursor" >/dev/null || { summary_lines 1; exit 1; }
    summary_lines 1 | grep -E "^ +5 +Tema" >/dev/null || { summary_lines 1; exit 1; }
    summary_lines 1 | grep -E "^ +7 +Bordes" >/dev/null || { summary_lines 1; exit 1; }
    summary_lines 1 | grep -E "^ +18 +Terminal" >/dev/null'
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

# --- Tema del escritorio ------------------------------------------------------------------

# temas «ya descargados» en la caché, con la misma estructura que sus repositorios (y un «colors» de cada tema)
fake_temas_js='C="$TEMA_CACHE"
    desk() { mkdir -p "$1/widgets"; echo "<svg id=\"$2\"/>" > "$1/widgets/panel-background.svg"; echo "[Colors:Window]" > "$1/colors"
             printf "[Desktop Entry]\nName=%s\nName[de]=%s\nX-KDE-PluginInfo-Name=%s\n\n[ContrastEffect]\nenabled=false\n" "$2" "$2" "$2" > "$1/metadata.desktop"; }
    deskjson() { printf "{\n  \"KPlugin\": {\n    \"Authors\": [\n      {\n        \"Name\": \"Vince Liuice\"\n      }\n    ],\n    \"Id\": \"%s\",\n    \"Name\": \"%s\"\n  },\n  \"X-Plasma-API\": \"5.0\"\n}\n" "$2" "$2" > "$1/metadata.json"; }
    aur() { mkdir -p "$1"; echo "[General]" > "$1/${1##*/}rc"; echo "<svg/>" > "$1/close.svg"
            printf "[Desktop Entry]\nName=%s\nX-KDE-PluginInfo-Name=%s\n" "${1##*/}" "${1##*/}" > "$1/metadata.desktop"; deskjson "$1" "${1##*/}"; }
    for v in Orchis Orchis-dark; do desk "$C/orchis/plasma/desktoptheme/$v" "$v"; aur "$C/orchis/aurorae/$v"; done
    mkdir -p "$C/orchis/plasma/desktoptheme/icons"; echo "<svg/>" > "$C/orchis/plasma/desktoptheme/icons/audio.svg"
    for v in Graphite Graphite-light Graphite-dark; do desk "$C/graphite/plasma/desktoptheme/$v" "$v"; deskjson "$C/graphite/plasma/desktoptheme/$v" "$v"; done
    echo "<svg/>" > "$C/graphite/plasma/desktoptheme/Graphite/widgets/solo-base.svg"
    for v in Graphite-light-round Graphite-dark-round; do aur "$C/graphite/aurorae/$v"; done
    desk "$C/gently/Gently-Color Plasma Theme/Gently-Color-Plasma" Gently-Color-Plasma
    for v in Gently-Light-Color-Aurorae-6 Gently-Dark-Color-Aurorae-6; do aur "$C/gently/Gently-Color Window Decorations/$v"; done
    touch "$C/orchis/.minimo-ok" "$C/graphite/.minimo-ok" "$C/gently/.minimo-ok"
    fetch() { echo "fetch $1" >> "$OUT/fetch-$$.log"; return 1; }
    kw() { echo "kw $*" >> "$OUT/kw-$$.log"; }; kdel() { echo "kdel $*" >> "$OUT/kw-$$.log"; }
    aurorae_lib() { echo kwin_aurorae; }'

test_tema_files_layout() {  # estilo y decoración con nombres de Minimo, sin «colors», en la variante del modo
  in_minimo dev "$fake_temas_js"'
    for t in orchis graphite gently; do for m in claro oscuro; do
      S_TEMA=$t S_MODO=$m; resolve; apply_tema >/dev/null
      S="$D/plasma/desktoptheme/minimo-$t"
      [[ $PLASMA_STYLE == minimo-$t && -d "$S/widgets" ]] || { echo "$t/$m: sin estilo ($PLASMA_STYLE)"; exit 1; }
      [[ ! -e "$S/colors" ]] || { echo "$t/$m: quedó el archivo colors"; exit 1; }
      grep -qx "X-KDE-PluginInfo-Name=minimo-$t" "$S/metadata.desktop" || { echo "$t/$m: id del estilo"; cat "$S/metadata.desktop"; exit 1; }
      ! grep -q "^Name\[" "$S/metadata.desktop" || { echo "$t/$m: nombres traducidos del tema"; exit 1; }
      grep -q "^\[ContrastEffect\]" "$S/metadata.desktop" || { echo "$t/$m: se perdió [ContrastEffect]"; exit 1; }
      dn=Minimo${t^}; [[ $m == oscuro ]] && dn+=-oscuro
      A="$D/aurorae/themes/$dn"
      [[ $TEMA_DECO == "$dn" && -f "$A/${dn}rc" && -f "$A/close.svg" ]] || { echo "$t/$m: decoración $TEMA_DECO"; ls "$A"; exit 1; }
      [[ $(find "$A" -name "*rc" | wc -l) -eq 1 ]] || { echo "$t/$m: rc de más"; exit 1; }
      grep -qx "X-KDE-PluginInfo-Name=$dn" "$A/metadata.desktop" && grep -q "\"Id\": \"$dn\"" "$A/metadata.json" \
        || { echo "$t/$m: metadatos de la decoración"; exit 1; }
      [[ $(ls -d "$D/aurorae/themes/"Minimo* | wc -l) -eq 1 ]] || { echo "$t/$m: quedan otras decoraciones"; ls "$D/aurorae/themes"; exit 1; }
      [[ $(ls -d "$D/plasma/desktoptheme/"minimo-* | wc -l) -eq 1 ]] || { echo "$t/$m: quedan otros estilos"; exit 1; }
      lista=$(tema_archivos)
      while IFS= read -r d; do grep -qxF "${d#"$D"/}" <<<"$lista" || { echo "restaurar no conoce $d"; exit 1; }
      done < <(ls -d "$D/plasma/desktoptheme/"minimo-* "$D/aurorae/themes/"Minimo*)
    done; done
    S="$D/plasma/desktoptheme/minimo-graphite"; S_TEMA=graphite S_MODO=oscuro; resolve; apply_tema >/dev/null
    [[ -f "$S/widgets/solo-base.svg" ]] || { echo "graphite: falta la base"; exit 1; }
    grep -q "Graphite-dark" "$S/widgets/panel-background.svg" || { echo "graphite: falta la capa oscura"; exit 1; }
    grep -q "\"Id\": \"minimo-graphite\"" "$S/metadata.json" && grep -q "\"Name\": \"Vince Liuice\"" "$S/metadata.json" \
      || { echo "graphite: metadata.json"; cat "$S/metadata.json"; exit 1; }
    S_TEMA=orchis; resolve; apply_tema >/dev/null
    [[ -f "$D/plasma/desktoptheme/minimo-orchis/icons/audio.svg" ]] || { echo "orchis: sin iconos del estilo"; exit 1; }
    [[ ! -s "$OUT/fetch-$$.log" ]] || { echo "descargó con la caché llena"; exit 1; }'
}

test_tema_applies_style_and_decoration() {  # el estilo y la decoración del tema llegan a Plasma y KWin
  in_minimo dev "$fake_temas_js"'
    plasma-apply-desktoptheme() { echo "estilo $1" >> "$OUT/kw-$$.log"; }
    S_TEMA=gently S_MODO=claro S_BOTONES=breeze; resolve; apply_tema >/dev/null; WALL=""; apply_look >/dev/null; apply_buttons >/dev/null
    grep -qx "estilo minimo-gently" "$OUT/kw-$$.log" || { echo "no aplicó el estilo"; exit 1; }
    grep -qx "kw kwinrc org.kde.kdecoration2 theme __aurorae__svg__MinimoGently" "$OUT/kw-$$.log" || { echo "sin decoración"; exit 1; }
    grep -qx "kw kwinrc org.kde.kdecoration2 ButtonsOnRight IAX" "$OUT/kw-$$.log" || { echo "cambió la posición de los botones"; exit 1; }
    [[ "$(name_of "$(botones_arr)" breeze)" == "Los del tema" ]] || { echo "etiqueta de los botones"; exit 1; }
    : > "$OUT/kw-$$.log"; S_BOTONES=color; resolve; apply_buttons >/dev/null      # los círculos de Minimo mandan
    grep -qx "kw kwinrc org.kde.kdecoration2 theme __aurorae__svg__MinimoCirculos" "$OUT/kw-$$.log" || { echo "sin círculos"; exit 1; }
    : > "$OUT/kw-$$.log"; S_TEMA=minimo S_BOTONES=breeze; resolve; apply_tema >/dev/null; apply_look >/dev/null; apply_buttons >/dev/null
    grep -qx "estilo minimo" "$OUT/kw-$$.log" || { echo "no volvió al estilo de Minimo"; exit 1; }
    grep -qx "kw kwinrc org.kde.kdecoration2 theme Breeze" "$OUT/kw-$$.log" || { echo "no volvió Breeze"; exit 1; }
    [[ ! -e "$D/plasma/desktoptheme/minimo-gently" && -z "$(ls "$D/aurorae/themes" 2>/dev/null | grep -v MinimoCirculos)" ]] \
      || { echo "quedaron archivos del tema"; exit 1; }
    [[ "$(name_of "$(botones_arr)" breeze)" == "Íconos actuales" ]]'
}

# temas con colores fijos, como los de verdad: fondos y acento de Orchis, máscaras y sombras que no se tocan
fake_temas_color_js='P="$C/orchis/plasma/desktoptheme"; A="$C/orchis/aurorae"
    printf "%s" "<svg xmlns=\"http://www.w3.org/2000/svg\"><defs><linearGradient id=\"g\"><stop style=\"stop-color:#000000\"/></linearGradient></defs><g id=\"mask-center\"><rect id=\"m\" fill=\"#000000\"/></g><rect id=\"center\" style=\"fill:#000000;opacity:0.95\"/><rect id=\"shadow-top\" fill=\"#000000\"/><rect id=\"topleft\" fill=\"#1a1a1a\" opacity=\"0.05\"/><rect id=\"hint-top-margin\" fill=\"#4285f4\"/><path id=\"foco\" style=\"stroke:#1A73E8\" fill=\"none\"/></svg>" > "$P/Orchis-dark/widgets/panel-background.svg"
    printf "%s" "<svg><rect id=\"center\" fill=\"#ffffff\"/><rect id=\"left\" fill=\"#f5f5f5\"/></svg>" > "$P/Orchis/widgets/panel-background.svg"
    mkdir -p "$P/Orchis-dark/dialogs"; printf "%s" "<svg><rect id=\"center\" fill=\"#282828\"/></svg>" | gzip -c > "$P/Orchis-dark/dialogs/background.svgz"
    for v in Orchis Orchis-dark; do
      a="#ffffff" i="#ececec"; [[ $v == Orchis-dark ]] && a="#212121" i="#1c1c1c"
      printf "%s" "<svg><style id=\"current-color-scheme\">.ColorScheme-ButtonFocus{color:#333333;}.ColorScheme-Text{color:#e0e0e0;}</style><g id=\"decoration-top\"><rect fill=\"$a\"/></g><g id=\"decoration-inactive-top\"><rect fill=\"$i\"/></g><rect id=\"mask-top\" fill=\"$a\"/><rect class=\"ColorScheme-ButtonFocus\" fill=\"currentColor\"/></svg>" > "$A/$v/decoration.svg"
      printf "[General]\nActiveTextColor=255,255,255\nActiveTextColor=0,0,0\nUseTextShadow=true\n" > "$A/$v/${v}rc"
    done'

test_tema_recolor_follows_tono() {  # el tema descargado toma el modo, el tono y el acento de Minimo
  command -v python3 >/dev/null || { echo "sin python3"; return 77; }
  in_minimo dev "$fake_temas_js; $fake_temas_color_js"'
    S="$D/plasma/desktoptheme/minimo-orchis"
    declare -A tb
    for tono in rojo azul; do
      S_TEMA=orchis S_MODO=oscuro S_TONO=$tono S_ACENTO=verde; resolve; apply_tema >/dev/null
      p=$(cat "$S/widgets/panel-background.svg"); dn="$D/aurorae/themes/MinimoOrchis-oscuro"; d=$(cat "$dn/decoration.svg")
      # Plasma: el fondo y el acento pasan a clases del esquema; máscaras, sombras, guías y brillos quedan igual
      grep -q "<rect id=\"center\" style=\"fill:currentColor;opacity:0.95\" class=\"ColorScheme-Background\" />" <<<"$p" \
        || { echo "$tono: fondo del panel"; echo "$p"; exit 1; }
      grep -q "id=\"foco\" style=\"stroke:currentColor\" fill=\"none\" class=\"ColorScheme-Highlight\"" <<<"$p" || { echo "$tono: acento"; echo "$p"; exit 1; }
      grep -q "<rect id=\"m\" fill=\"#000000\"/>" <<<"$p" && grep -q "<rect id=\"shadow-top\" fill=\"#000000\"/>" <<<"$p" \
        && grep -q "id=\"hint-top-margin\" fill=\"#4285f4\"" <<<"$p" && grep -q "stop-color:#000000" <<<"$p" \
        && grep -q "id=\"topleft\" fill=\"#1a1a1a\"" <<<"$p" || { echo "$tono: tocó máscaras, sombras o brillos"; echo "$p"; exit 1; }
      grep -q "current-color-scheme\">.ColorScheme-Background{color:$TB;}.ColorScheme-Highlight{color:$ACCHEX;}" <<<"$p" \
        || { echo "$tono: hoja de estilo del panel"; echo "$p"; exit 1; }
      # .svgz: sigue siendo gzip válido y también se recolorea
      z=$(gzip -dc "$S/dialogs/background.svgz") || { echo "$tono: svgz roto"; exit 1; }
      grep -q "fill=\"currentColor\" class=\"ColorScheme-Background\"" <<<"$z" && ! grep -q "#282828" <<<"$z" || { echo "$tono: svgz $z"; exit 1; }
      # barra de título: colores fijos de Minimo, texto del rc y contorno suave del tono
      grep -q "<g id=\"decoration-top\"><rect fill=\"$TB\" /></g>" <<<"$d" && grep -q "<g id=\"decoration-inactive-top\"><rect fill=\"$TBI\" /></g>" <<<"$d" \
        || { echo "$tono: barra de título"; echo "$d"; exit 1; }
      grep -q "<rect id=\"mask-top\" fill=\"#212121\"/>" <<<"$d" || { echo "$tono: tocó la máscara de la barra"; exit 1; }
      grep -q "ButtonFocus{color:$CI;}.ColorScheme-Text{color:$INK;}" <<<"$d" || { echo "$tono: estilos de la barra"; echo "$d"; exit 1; }
      rc="$dn/MinimoOrchis-oscurorc"
      [[ $(grep -c "^ActiveTextColor=" "$rc") -eq 1 ]] && grep -qx "ActiveTextColor=$TXT_RGB" "$rc" && grep -qx "InactiveTextColor=$TXTI_RGB" "$rc" \
        && grep -qx "UseTextShadow=false" "$rc" || { echo "$tono: rc"; cat "$rc"; exit 1; }
      ! sed "s/<rect id=\"mask-top\"[^>]*>//" <<<"$d" | grep -qi "#212121\|#1c1c1c" || { echo "$tono: quedó el color original"; exit 1; }
      tb[$tono]=$TB
    done
    [[ ${tb[rojo]} != "${tb[azul]}" ]] || { echo "rojo y azul dan la misma barra"; exit 1; }
    # cada vez se parte del tema original: un segundo cambio no arrastra el anterior
    S_TONO=rojo; resolve; apply_tema >/dev/null
    grep -q "<rect fill=\"${tb[rojo]}\" />" "$D/aurorae/themes/MinimoOrchis-oscuro/decoration.svg" || { echo "no volvió a rojo"; exit 1; }
    # modo claro: otros colores de origen, el mismo resultado
    S_MODO=claro S_TONO=verde; resolve; apply_tema >/dev/null
    p=$(cat "$S/widgets/panel-background.svg"); d=$(cat "$D/aurorae/themes/MinimoOrchis/decoration.svg")
    ! grep -q "#ffffff\|#f5f5f5" <<<"$p" && [[ $(grep -o "ColorScheme-Background\"" <<<"$p" | wc -l) -eq 2 ]] || { echo "claro: panel $p"; exit 1; }
    grep -q "<rect fill=\"$TB\" />" <<<"$d" && grep -q "<rect fill=\"$TBI\" />" <<<"$d" || { echo "claro: barra $d"; exit 1; }'
}

test_tema_recolor_without_python() {  # sin python3: un aviso, el tema se instala igual
  in_minimo dev "$fake_temas_js"'
    command() { [[ "${2:-}" == python3 ]] && return 1; builtin command "$@"; }
    S_TEMA=gently; resolve; o=$(apply_tema 2>&1)
    [[ $(grep -c "Sin python3" <<<"$o") -eq 1 ]] || { echo "$o"; exit 1; }
    [[ -d "$D/plasma/desktoptheme/minimo-gently" && -n "$(ls "$D/aurorae/themes")" ]] || { echo "no instaló el tema"; exit 1; }'
}

test_tema_download_failure_keeps_minimo() {  # sin red: aviso, sigue con Minimo y nunca se detiene
  in_minimo dev '
    fetch() { return 1; }; git() { return 1; }
    for t in orchis gently; do
      S_TEMA=$t; resolve; apply_tema > "$OUT/tema-$$.out" 2>&1; o=$(cat "$OUT/tema-$$.out")
      [[ $S_TEMA == minimo && $PLASMA_STYLE == minimo && -z $TEMA_DECO ]] || { echo "$t: S_TEMA=$S_TEMA"; exit 1; }
      grep -q "No se pudo descargar el tema" <<<"$o" || { echo "$t: sin aviso"; echo "$o"; exit 1; }
      [[ -z "$(ls -A "$TEMA_CACHE" 2>/dev/null)" ]] || { echo "$t: quedó basura en la caché"; ls -A "$TEMA_CACHE"; exit 1; }
    done
    fetch() { echo "no es el archivo fijado" > "$2"; }                 # huella distinta: se descarta
    S_TEMA=orchis; resolve; apply_tema > "$OUT/tema-$$.out" 2>&1; o=$(cat "$OUT/tema-$$.out")
    [[ $S_TEMA == minimo ]] && grep -q "no coincide con la huella esperada (sha256)" <<<"$o" || { echo "aceptó otra huella: $o"; exit 1; }
    [[ -z "$(ls -A "$TEMA_CACHE" 2>/dev/null)" ]] || { echo "quedó la descarga mala"; ls -A "$TEMA_CACHE"; exit 1; }'
}

test_tema_download_extracts_only_needed() {  # del .tar.gz solo se guardan el estilo y la decoración
  local src="$WORK/repo-tgz"; mkdir -p "$src/Orchis-kde-main"
  ( cd "$src/Orchis-kde-main" || exit 1
    for v in Orchis Orchis-dark; do mkdir -p "plasma/desktoptheme/$v" "aurorae/$v"; echo x > "plasma/desktoptheme/$v/metadata.desktop"; echo x > "aurorae/$v/${v}rc"; done
    mkdir -p plasma/desktoptheme/icons Kvantum/Orchis wallpaper; echo x > plasma/desktoptheme/icons/a.svg
    echo x > Kvantum/Orchis/Orchis.kvconfig; echo x > wallpaper/w.jpg; ln -s /etc/passwd plasma/desktoptheme/Orchis/enlace )
  tar -czf "$src/o.tgz" -C "$src" Orchis-kde-main || return 1
  in_minimo dev "
    DESCARGAS[orchis]=\"\$(descarga_url orchis) \$(sha256_de \"$src/o.tgz\")\"     # la huella del .tar.gz de prueba
    fetch() { [[ \$1 == https://codeload.github.com/vinceliuice/Orchis-kde/tar.gz/b2a96919eee40264e79db402b915f926436100ad ]] && cp \"$src/o.tgz\" \"\$2\"; }
    d=\$(tema_fuente orchis 2>/dev/null)
    [[ \$d == \$TEMA_CACHE/orchis && -f \$d/.minimo-ok && -d \$d/aurorae/Orchis-dark ]] || { echo \"no quedó en la caché: \$d\"; exit 1; }
    [[ ! -e \$d/Kvantum && ! -e \$d/wallpaper ]] || { echo \"se guardó de más\"; exit 1; }
    [[ ! -L \$d/plasma/desktoptheme/Orchis/enlace ]] || { echo \"quedó un enlace\"; exit 1; }
    fetch() { echo otra >> \"\$OUT/fetch2-\$\$.log\"; return 1; }
    [[ \$(tema_fuente orchis 2>/dev/null) == \$d && ! -e \$OUT/fetch2-\$\$.log ]] || { echo \"se volvió a descargar\"; exit 1; }"
}

test_tema_wizard_and_cli() {
  in_minimo dev '
    header() { :; }; step_tema "" < <(printf "3\n") >/dev/null 2>&1
    [[ $S_TEMA == graphite ]] || { echo "S_TEMA=$S_TEMA"; exit 1; }
    S_TEMA=gently S_BORDES="#a1b2c3"; save_state; S_TEMA=minimo S_BORDES=no APPLIED_BORDES=""; load_state
    [[ $S_TEMA == gently && $S_BORDES == "#a1b2c3" && $APPLIED_BORDES == "#a1b2c3" ]] || { echo "estado: $S_TEMA $S_BORDES $APPLIED_BORDES"; exit 1; }
    printf "TEMA=nada\nBORDES=personalizado\nBORDES_APLICADOS=#zzzzzz\n" > "$STATE"; S_TEMA=minimo S_BORDES=no APPLIED_BORDES=""; load_state
    [[ $S_TEMA == minimo && $S_BORDES == no && -z $APPLIED_BORDES ]] || { echo "aceptó valores malos"; exit 1; }'
  local o rc
  o=$(run_minimo bundle --tema fucsia); rc=$?
  if ! [[ $rc -eq 1 ]] || ! grep -q 'Valor no válido: fucsia' <<<"$o"; then echo "--tema fucsia: $o"; return 1; fi
  o=$(run_minimo bundle --help)
  if ! grep -q -- '--tema' <<<"$o" || ! grep -q -- '--bordes' <<<"$o"; then echo "ayuda sin --tema/--bordes"; return 1; fi
}

# --- Bordes de ventana --------------------------------------------------------------------

test_bordes_cli_values() {
  in_minimo dev '
    for v in no tema acento azul gris "#5E81AC" 5e81ac; do (set_bordes "$v" && echo "$S_BORDES") || { echo "rechazó $v"; exit 1; }; done > "$OUT/b-$$"
    [[ "$(tail -n 2 "$OUT/b-$$" | sort -u)" == "#5e81ac" ]] || { echo "hex sin normalizar"; cat "$OUT/b-$$"; exit 1; }
    for v in auto personalizado color "#12345" "#gggggg" fucsia ""; do
      ! (set_bordes "$v" >/dev/null 2>&1) || { echo "aceptó «$v»"; exit 1; }
    done'
  local o rc; o=$(run_minimo bundle --bordes "#12345"); rc=$?
  [[ $rc -eq 1 ]] && grep -q 'Valor no válido: #12345' <<<"$o"
}

test_bordes_colors() {  # el color de la línea según la elección, el modo y el tono
  in_minimo dev '
    c() { S_MODO=$1 S_TONO=$2 S_BORDES=$3; borde_rgb; }
    [[ $(c oscuro neutro tema) == 70,82,106 ]]   || { echo "oscuro: $(c oscuro neutro tema)"; exit 1; }   # más clara que la ventana (43,49,60)
    [[ $(c claro neutro tema) == 166,177,195 ]]  || { echo "claro: $(c claro neutro tema)"; exit 1; }    # más oscura que la ventana (236,239,243)
    [[ $(c oscuro rojo tema) == "$(hex2rgb "$(cut -d" " -f3 <<<"${WPAL[oscuro:rojo]}")")" ]] || { echo "tono rojo"; exit 1; }
    [[ $(c claro azul tema) == "$(hex2rgb "$(cut -d" " -f8 <<<"${WPAL[claro:azul]}")")" ]] || { echo "tono azul claro"; exit 1; }
    [[ -z $(c oscuro neutro acento) && -z $(c oscuro neutro no) ]] || { echo "acento/no con color fijo"; exit 1; }
    [[ $(c oscuro neutro azul) == 111,163,224 && $(c claro neutro azul) == 52,127,216 ]] || { echo "azul fijo"; exit 1; }
    [[ $(c claro neutro "#a1b2c3") == 161,178,195 ]] || { echo "personalizado"; exit 1; }'
}

test_bordes_effect_config() {  # línea fina sin brillo; acento con la paleta de Plasma; color propio en R,G,B
  in_minimo dev "$fake_temas_js"'
    efecto_bordes() { return 0; }; L="$OUT/kw-$$.log"
    S_BORDES=acento S_ACENTO=auto; resolve; apply_bordes >/dev/null
    for k in "Round-Corners ActiveOutlineUsePalette true" "Round-Corners InactiveOutlineUsePalette true" "Round-Corners ActiveOutlinePalette 12" \
             "Round-Corners ActiveOutlineUseCustom false" "Round-Corners SecondOutlineThickness 0" "Round-Corners InactiveSecondOutlineThickness 0" \
             "Round-Corners OuterOutlineThickness 0" "Round-Corners OutlineIsGradient false" "Round-Corners OutlineThickness 1.5" \
             "Round-Corners InactiveOutlineAlpha 110" "Round-Corners Size 10" "Round-Corners DisableOutlineMaximize true" \
             "Plugins kwin4_effect_shapecornersEnabled true"; do
      grep -qx "kw kwinrc $k" "$L" || { echo "falta: $k"; exit 1; }
    done
    : > "$L"; S_BORDES="#a1b2c3"; resolve; apply_bordes >/dev/null
    grep -qx "kw kwinrc Round-Corners OutlineColor 161,178,195" "$L" && grep -qx "kw kwinrc Round-Corners InactiveOutlineColor 161,178,195" "$L" \
      && grep -qx "kw kwinrc Round-Corners ActiveOutlineUseCustom true" "$L" && grep -qx "kw kwinrc Round-Corners ActiveOutlineUsePalette false" "$L" \
      || { echo "color propio"; cat "$L"; exit 1; }
    : > "$L"; S_BORDES=tema S_MODO=oscuro S_TONO=neutro; resolve; apply_bordes >/dev/null
    grep -qx "kw kwinrc Round-Corners OutlineColor 70,82,106" "$L" || { echo "según el tema"; exit 1; }
    for k in "${BORDE_KEYS[@]}"; do grep -q "^kw kwinrc Round-Corners $k " "$L" || { echo "BORDE_KEYS no escrita: $k"; exit 1; }; done
    [[ $(grep -c "^kw kwinrc Round-Corners " "$L") -eq ${#BORDE_KEYS[@]} ]] || { echo "se escribe una clave que no está en BORDE_KEYS"; exit 1; }'
}

test_bordes_missing_effect() {  # sin el efecto: dice cómo instalarlo y guarda la elección igual
  in_minimo dev "$fake_temas_js"'
    efecto_bordes() { return 1; }; bordes_comando() { echo "sudo apt install kwin-effect-roundcorners"; }
    S_BORDES=tema; resolve; o=$(apply_bordes 2>&1)
    grep -q "Rounded Corners" <<<"$o" && grep -q "sudo apt install kwin-effect-roundcorners" <<<"$o" || { echo "$o"; exit 1; }
    grep -qx "kw kwinrc Plugins kwin4_effect_shapecorners".*"Enabled true" "$OUT/kw-$$.log" || { echo "no guardó la configuración"; exit 1; }
    header() { :; }; o=$(bordes_nota); grep -q "Rounded Corners" <<<"$o" || { echo "el paso no avisa"; exit 1; }'
}

# qué hay instalado, simulado: CON = comandos que existen, SIN = los que faltan (sudo, paru, add-apt-repository…)
fake_efecto_js='command() { if [[ "${1:-}" == -v ]]; then [[ " ${SIN:-} " == *" $2 "* ]] && return 1
                  [[ " ${CON:-} " == *" $2 "* ]] && { echo "/x/$2"; return 0; }; fi; builtin command "$@"; }
    OS_RELEASE="$OUT/os-release-$$"; L="$OUT/sudo-$$.log"; : > "$L"; rm -f "$OUT/efecto-$$"
    efecto_bordes() { [[ -e "$OUT/efecto-$$" ]]; }
    sudo() { echo "sudo $*" >> "$L"; [[ " $* " == *" ${FALLA:-nada} "* ]] && return 1
             [[ "$*" == "apt install -y kwin-effect"* || "$*" == "dnf install -y kwin-effect"* ]] && touch "$OUT/efecto-$$"; return 0; }
    paru() { echo "paru $*" >> "$L"; touch "$OUT/efecto-$$"; }; yay() { echo "yay $*" >> "$L"; touch "$OUT/efecto-$$"; }
    apt-get() { return 0; }                      # la simulación de apt: no quita nada (nunca el apt real)
    so() { printf "%b\n" "$1" > "$OS_RELEASE"; }'

test_efecto_plan_por_distro() {  # los comandos exactos según la distribución, la sesión y lo que hay instalado
  in_minimo dev "$fake_efecto_js"'
    P="ppa:matinlotfali/kde-rounded-corners"
    while IFS="|" read -r os ses con sin tipo want; do
      so "$os"; XDG_SESSION_TYPE=$ses CON=$con SIN=$sin; efecto_plan
      got=$(IFS=";"; echo "${EF_CMDS[*]}")
      [[ $EF_TIPO == "$tipo" && "$got" == "$want" ]] || { echo "$os/$ses: $EF_TIPO [$got]"; echo "quería: $tipo [$want]"; exit 1; }
    done <<FIN
ID=ubuntu|wayland|sudo add-apt-repository||sudo|sudo add-apt-repository -y $P;sudo apt update;sudo apt install -y kwin-effect-roundcorners
ID=kubuntu\nID_LIKE=ubuntu debian|x11|sudo add-apt-repository||sudo|sudo add-apt-repository -y $P;sudo apt update;sudo apt install -y kwin-effect-roundcorners-x11
ID=ubuntu|wayland|sudo|add-apt-repository|sudo|sudo apt install -y software-properties-common;sudo add-apt-repository -y $P;sudo apt update;sudo apt install -y kwin-effect-roundcorners
ID=neon\nID_LIKE="ubuntu debian"|wayland|sudo add-apt-repository||sudo|sudo add-apt-repository -y $P;sudo apt update;sudo apt install -y kwin-effect-roundcorners-neon
ID=neon|x11|sudo add-apt-repository||sudo|sudo add-apt-repository -y $P;sudo apt update;sudo apt install -y kwin-effect-roundcorners-x11-neon
ID=fedora|wayland|sudo||sudo|sudo dnf copr enable -y matinlotfali/KDE-Rounded-Corners;sudo dnf install -y kwin-effect-roundcorners
ID=fedora|x11|sudo||sudo|sudo dnf copr enable -y matinlotfali/KDE-Rounded-Corners;sudo dnf install -y kwin-effect-roundcorners-x11
ID=endeavouros\nID_LIKE=arch|wayland|paru|yay|ayudante|paru -S --needed kwin-effect-rounded-corners-git
ID=arch|x11|yay|paru|ayudante|yay -S --needed kwin-effect-rounded-corners-x11-git
ID=arch|wayland||paru yay|aur|
ID=opensuse-tumbleweed\nID_LIKE="opensuse suse"|wayland|sudo||enlace|
ID=ubuntu|wayland|add-apt-repository|sudo|sin-sudo|sudo add-apt-repository -y $P;sudo apt update;sudo apt install -y kwin-effect-roundcorners
FIN
    so "ID=arch"; XDG_SESSION_TYPE=wayland SIN="paru yay"; [[ "$(bordes_comando)" == "AUR: kwin-effect-rounded-corners-git"* ]] || { bordes_comando; exit 1; }
    so "ID=fedora"; CON=sudo SIN=""; [[ "$(bordes_comando)" == *"-y matinlotfali/KDE-Rounded-Corners && sudo dnf install -y kwin-effect-roundcorners" ]] \
      || { bordes_comando; exit 1; }
    [[ "$(efecto_desinstalar)" == "sudo dnf remove kwin-effect-roundcorners" ]] || { efecto_desinstalar; exit 1; }
    so "ID=neon"; XDG_SESSION_TYPE=x11; CON="sudo add-apt-repository"
    [[ "$(efecto_desinstalar)" == "sudo apt remove kwin-effect-roundcorners-x11-neon" ]] || { efecto_desinstalar; exit 1; }
    [[ ! -s "$L" ]] || { echo "ejecutó algo solo por mirar"; cat "$L"; exit 1; }'
}

test_efecto_pregunta_en_el_paso() {  # el paso Bordes pregunta [s/N]; solo con «s» usa sudo, y nunca se detiene
  in_minimo dev "$fake_efecto_js"'
    header() { :; }; ALLOW_BACK=1; so "ID=ubuntu"; XDG_SESSION_TYPE=x11; CON="sudo add-apt-repository"
    paso() { printf "%s\n" "$@" > "$OUT/in-$$"; step_bordes "" < "$OUT/in-$$" > "$OUT/paso-$$" 2>&1; }   # sin subshell: S_BORDES queda
    limpio() { sed "s/\x1b\[[0-9;]*m//g" "$OUT/paso-$$"; }
    for r in n ""; do                                               # «n» y Enter (por defecto: no)
      paso 3 "" "$r" ""; o=$(limpio)
      grep -q "Los bordes necesitan el efecto «Rounded Corners». Se ejecutará:" <<<"$o" \
        && grep -q "sudo apt install -y kwin-effect-roundcorners-x11" <<<"$o" && grep -q "¿Instalarlo ahora? Te pedirá tu contraseña de administrador. \[s/N\]" <<<"$o" \
        || { echo "sin pregunta: $o"; exit 1; }
      [[ ! -s "$L" && $S_BORDES == acento ]] || { echo "«$r»: usó sudo o perdió la elección"; cat "$L"; exit 1; }
      grep -q "no se instala. Tu elección queda guardada" <<<"$o" || { echo "$o"; exit 1; }
    done
    paso 3 "" s ""; o=$(limpio)                                                # sí: solo esos comandos, en orden
    [[ "$(cat "$L")" == "sudo add-apt-repository -y ppa:matinlotfali/kde-rounded-corners
sudo apt update
sudo apt install -y kwin-effect-roundcorners-x11" ]] || { echo "comandos:"; cat "$L"; exit 1; }
    grep -q "Efecto instalado." <<<"$o" && grep -q "cerrar sesión y volver a entrar" <<<"$o" || { echo "$o"; exit 1; }
    : > "$L"; paso 3 "" ""; o=$(limpio); [[ ! -s "$L" ]] && ! grep -q "Instalarlo" <<<"$o" || { echo "preguntó con el efecto ya instalado"; exit 1; }
    rm -f "$OUT/efecto-$$"; paso 1; o=$(limpio); ! grep -q "Instalarlo" <<<"$o" && [[ $S_BORDES == no ]] || { echo "preguntó sin bordes"; exit 1; }
    paso 4 7 "" n ""; o=$(limpio); grep -q "Instalarlo" <<<"$o" && [[ $S_BORDES == azul ]] || { echo "color de la lista: $S_BORDES $o"; exit 1; }
    FALLA=update; : > "$L"; paso 2 "" s ""; rc=$?; o=$(limpio)                # si falla: aviso, sigue, la elección queda
    [[ $rc -eq 0 && $S_BORDES == tema ]] && grep -q "No se pudo instalar el efecto (falló: sudo apt update)" <<<"$o" \
      && ! grep -q "apt install" "$L" || { echo "fallo: $o"; cat "$L"; exit 1; }
    FALLA=""; : > "$L"; so "ID=arch"; SIN="paru yay"; paso 3 "" ""; o=$(limpio)   # Arch sin ayudante: solo instrucciones
    ! grep -q "Instalarlo" <<<"$o" && grep -q "AUR: kwin-effect-rounded-corners-x11-git" <<<"$o" && [[ ! -s "$L" ]] || { echo "arch: $o"; exit 1; }
    SIN=""; CON=paru; paso 3 "" s ""; o=$(limpio); [[ "$(cat "$L")" == "paru -S --needed kwin-effect-rounded-corners-x11-git" ]] || { echo "paru:"; cat "$L"; exit 1; }
    rm -f "$OUT/efecto-$$"; : > "$L"; so "ID=ubuntu"; CON=add-apt-repository; SIN=sudo; paso 3 "" ""; o=$(limpio)   # sin sudo
    ! grep -q "Instalarlo" <<<"$o" && grep -q "No encontré sudo" <<<"$o" && [[ ! -s "$L" ]] || { echo "sin sudo: $o"; exit 1; }
    so "ID=opensuse-tumbleweed"; SIN=""; CON=sudo; paso 3 "" ""; o=$(limpio)                                       # otra distribución
    ! grep -q "Instalarlo" <<<"$o" && grep -q "github.com/matinlotfali/KDE-Rounded-Corners" <<<"$o" && [[ ! -s "$L" ]] || { echo "otra: $o"; exit 1; }
    MINIMO_LANG=en UI=en; so "ID=fedora"; paso 3 "" n ""; o=$(limpio)
    grep -q "Install it now? It will ask for your administrator password. \[y/N\]" <<<"$o" || { echo "$o"; exit 1; }'
}

test_efecto_sin_tty_solo_con_opcion() {  # sin pantalla (--si), sudo solo con --instalar-efecto; si falla, sigue
  in_minimo dev "$fake_temas_js; $fake_efecto_js"'
    so "ID=ubuntu"; CON="sudo add-apt-repository"; XDG_SESSION_TYPE=wayland
    S_BORDES=acento; resolve; o=$(apply_bordes 2>&1)
    [[ ! -s "$L" ]] && grep -q "Falta el efecto" <<<"$o" || { echo "usó sudo sin la opción"; cat "$L"; exit 1; }
    kr() { [[ "$3" == kwin4_effect_shapecornersEnabled ]] && echo true; return 0; }   # kwinrc ya dice «activado»
    INSTALAR_EFECTO=1; : > "$OUT/kw-$$.log"; apply_bordes > "$OUT/ap-$$" 2>&1; o=$(cat "$OUT/ap-$$")
    grep -qx "sudo apt install -y kwin-effect-roundcorners" "$L" && grep -q "se cargará del todo al cerrar sesión" <<<"$o" \
      && ! grep -q "Falta el efecto" <<<"$o" || { echo "con la opción: $o"; cat "$L"; exit 1; }
    grep -q "Effects.loadEffect kwin4_effect_shapecorners" "$OUT/calls.log" || { echo "no cargó el efecto"; exit 1; }
    grep -qx "kw kwinrc Plugins kwin4_effect_shapecornersEnabled true" "$OUT/kw-$$.log" || { echo "no lo activó"; exit 1; }
    : > "$L"; apply_bordes >/dev/null 2>&1; [[ ! -s "$L" ]] || { echo "reinstaló"; exit 1; }   # ya está: nada que hacer
    rm -f "$OUT/efecto-$$"; EF_INTENTADO=""; FALLA=update; o=$(apply_bordes 2>&1); rc=$?
    [[ $rc -eq 0 ]] && grep -q "No se pudo instalar el efecto" <<<"$o" && grep -q "Falta el efecto" <<<"$o" || { echo "fallo: $o"; exit 1; }
    # al deshacer Minimo el paquete se queda: se dice cómo quitarlo
    touch "$OUT/efecto-$$"; o=$(efecto_nota_desinstalar)
    [[ "$o" == *"Para quitarlo: sudo apt remove kwin-effect-roundcorners" ]] || { echo "$o"; exit 1; }
    grep -q efecto_nota_desinstalar <<<"$(declare -f do_restore)" && grep -q efecto_nota_desinstalar <<<"$(declare -f do_factory)" \
      || { echo "restaurar no lo menciona"; exit 1; }' || return 1
  local o
  o=$(run_minimo dev --help); grep -q -- "--instalar-efecto" <<<"$o" || { echo "falta en --help"; return 1; }
  o=$(run_minimo dev --instalar-efecto --bordes zz 2>&1); grep -q "Valor no válido: zz" <<<"$o" || { echo "opción no reconocida: $o"; return 1; }
}

test_bordes_wizard() {  # 4 abre los colores; el último pide un #RRGGBB y lo valida; 0 vuelve
  in_minimo dev '
    header() { :; }; efecto_bordes() { return 0; }; ALLOW_BACK=1
    n=$(( ${#BORDE_COLORES[@]} ))
    step_bordes "" < <(printf "%s\n" 4 "$n" zz 5E81AC) >/dev/null 2>&1
    [[ $S_BORDES == "#5e81ac" ]] || { echo "personalizado: $S_BORDES"; exit 1; }
    step_bordes "" < <(printf "%s\n" 4 7) >/dev/null 2>&1
    [[ $S_BORDES == azul ]] || { echo "lista: $S_BORDES"; exit 1; }
    step_bordes "" < <(printf "%s\n" 4 0 2) >/dev/null 2>&1
    [[ $S_BORDES == tema ]] || { echo "volver: $S_BORDES"; exit 1; }
    step_bordes "" < <(printf "%s\n" 4 "$n" 0 0 1) >/dev/null 2>&1
    [[ $S_BORDES == no ]] || { echo "volver desde el color propio: $S_BORDES"; exit 1; }
    S_BORDES=azul; summary_lines 0 | grep -E "Bordes +.*Azul" >/dev/null || { summary_lines 0; exit 1; }
    MINIMO_LANG=en UI=en; S_BORDES=tema S_TEMA=orchis
    o=$(summary_lines 0)
    grep -E "Window borders .*Match the theme" <<<"$o" >/dev/null && grep -E "Desktop theme .*Orchis" <<<"$o" >/dev/null \
      && grep -q "Theme.s own" <<<"$o" || { echo "$o"; exit 1; }'
}

test_bordes_no_undoes_only_minimo() {  # «No»: nada si nunca los puso Minimo; si los puso, vuelve lo tuyo
  in_minimo dev "$fake_temas_js"'
    L="$OUT/kw-$$.log"; S_BORDES=no APPLIED_BORDES=""; resolve; apply_bordes >/dev/null
    [[ ! -s "$L" ]] || { echo "tocó kwinrc sin haber puesto bordes"; exit 1; }
    mkdir -p "$BACKUP_DIR"; printf "[Plugins]\nkwin4_effect_shapecornersEnabled=true\n\n[Round-Corners]\nSize=20\n" > "$BACKUP_DIR/kwinrc"
    APPLIED_BORDES=tema; apply_bordes >/dev/null
    grep -qx "kw kwinrc Round-Corners Size 20" "$L" && grep -qx "kdel kwinrc Round-Corners OutlineColor" "$L" \
      && grep -qx "kw kwinrc Plugins kwin4_effect_shapecornersEnabled true" "$L" || { echo "no volvió lo tuyo"; cat "$L"; exit 1; }
    rm "$BACKUP_DIR/kwinrc"; : > "$L"; apply_bordes >/dev/null
    grep -qx "kw kwinrc Plugins kwin4_effect_shapecornersEnabled false" "$L" || { echo "no desactivó el efecto"; exit 1; }'
}

test_restore_removes_temas_and_bordes() {  # «Volver a como estaba» quita temas, caché y bordes de Minimo
  in_minimo dev "$fake_temas_js"'
    shell_stop() { :; }; shell_start() { :; }; systemctl() { :; }; fondo_vigia() { :; }; dolphin_fast() { :; }; bashrc_block() { :; }
    remove_entornos() { :; }; fc-cache() { :; }
    S_TEMA=graphite S_MODO=oscuro; resolve; apply_tema >/dev/null
    mkdir -p "$BACKUP_DIR" "$HOME/.config"; : > "$BACKUP_DIR/.archivos"
    printf "[Plugins]\nkwin4_effect_shapecornersEnabled=true\n[Round-Corners]\nSize=10\n" > "$HOME/.config/kwinrc"
    APPLIED_BORDES=acento; do_restore >/dev/null 2>&1
    [[ ! -e "$D/plasma/desktoptheme/minimo-graphite" && ! -e "$D/aurorae/themes/MinimoGraphite-oscuro" ]] || { echo "quedó el tema"; exit 1; }
    [[ ! -e "$TEMA_CACHE" ]] || { echo "quedó la caché"; exit 1; }
    grep -qx "kdel kwinrc Round-Corners Size" "$OUT/kw-$$.log" && grep -qx "kdel kwinrc Plugins kwin4_effect_shapecornersEnabled" "$OUT/kw-$$.log" \
      || { echo "no quitó los bordes"; cat "$OUT/kw-$$.log"; exit 1; }
    grep -q "tema_archivos" <<<"$(declare -f do_factory)" || { echo "restablecer de fábrica no conoce los temas"; exit 1; }'
}

# --- Bordes animados (arcoíris y parpadeo, con la versión del efecto que compila Minimo) ----------
# sobre fake_efecto_js: git y cmake falsos que anotan, paquetes del PPA «instalados» según PKGS, KWin 6.4.5
# y un sudo que, al instalar con cmake, deja un shader que conoce «animTime»
fake_anim_js='EA_SHADERS="$OUT/shaders-$$"; rm -rf "$EA_SHADERS"; mkdir -p "$EA_SHADERS"
    git() { echo "git $*" >> "$L"; [[ " $* " == *" ${FALLA:-nada} "* ]] && return 1; return 0; }
    cmake() { if [[ -n "${DESTDIR:-}" ]]; then   # instalación de prueba (sin sudo): deja los archivos que instalaría
                [[ -n "${SIN_PRUEBA:-}" ]] && return 1
                mkdir -p "$DESTDIR/usr/lib/qt6/plugins/kwin/effects/plugins" "$DESTDIR/usr/share/kwin/shaders"
                : > "$DESTDIR/usr/lib/qt6/plugins/kwin/effects/plugins/kwin4_effect_shapecorners.so"; : > "$DESTDIR/usr/share/kwin/shaders/shapecorners.frag"
                [[ -n "${FUERA_USR:-}" ]] && { mkdir -p "$DESTDIR/etc"; : > "$DESTDIR/etc/x"; }; return 0; fi
              echo "cmake $*" >> "$L"; [[ " $* " == *" ${FALLA:-nada} "* ]] && return 1; return 0; }
    apt-get() { [[ "$1" == -s ]] || return 1; local p
                if [[ "$2" == install ]]; then for p in ${QUITA_AL_INSTALAR:-}; do echo "Remv $p [1.0]"; done; return 0; fi
                shift 2; for p in "$@" ${ARRASTRA:-}; do echo "Remv $p [1.0]"; done; }
    dpkg() { [[ "$1" == -S && " ${DUENO:-} " == *" $2 "* ]]; }
    sudo() { echo "sudo $*" >> "$L"; [[ " $* " == *" ${FALLA:-nada} "* ]] && return 1
             if [[ "$*" == "cmake --install"* ]]; then mkdir -p "$EA_SHADERS/kwin/shaders"; echo "uniform float animTime;" > "$EA_SHADERS/kwin/shaders/shapecorners.frag"; fi; return 0; }
    dpkg-query() { [[ " ${PKGS:-} " == *" ${!#} "* ]] && printf "install ok installed"; return 0; }
    rpm() { [[ " ${PKGS:-} " == *" ${!#} "* ]]; }; pacman() { [[ " ${PKGS:-} " == *" ${!#} "* ]]; }
    kwin_wayland() { echo "kwin 6.4.5"; }; kwin_x11() { echo "kwin 6.4.5"; }
    bordes_recargar() { :; }; header() { :; }'

test_bordes_animados_opciones() {  # arcoíris y parpadeo: lista, texto de Reconfigurar, estado y claves de kwinrc
  in_minimo dev "$fake_temas_js; $fake_efecto_js; $fake_anim_js"'
    sin() { sed "s/\x1b\[[0-9;]*m//g"; }
    S_BORDES=arcoiris S_ARCOIRIS=lento S_PARPADEO=si; [[ "$(bordes_text | sin)" == *"Arcoíris · lento · parpadeo suave" ]] || { bordes_text; exit 1; }
    S_BORDES=acento S_PARPADEO=no; [[ "$(bordes_text | sin)" == *"Color de acento · fijo" ]] || { bordes_text; exit 1; }
    S_BORDES=no; [[ "$(bordes_text | sin)" == "No, como KDE" ]] || { bordes_text; exit 1; }
    MINIMO_LANG=en UI=en; S_BORDES=arcoiris S_ARCOIRIS=rapido S_PARPADEO=no; [[ "$(bordes_text | sin)" == *"Rainbow · fast · steady" ]] || { bordes_text; exit 1; }
    MINIMO_LANG=es UI=es
    S_BORDES=arcoiris S_ARCOIRIS=medio S_PARPADEO=si; save_state; S_BORDES=no S_ARCOIRIS=estatico S_PARPADEO=no; load_state
    [[ $S_BORDES == arcoiris && $S_ARCOIRIS == medio && $S_PARPADEO == si ]] || { echo "estado: $S_BORDES $S_ARCOIRIS $S_PARPADEO"; exit 1; }
    printf "ARCOIRIS=loco\nPARPADEO=quizas\n" >> "$STATE"; load_state; [[ $S_ARCOIRIS == medio && $S_PARPADEO == si ]] || { echo "aceptó valores raros"; exit 1; }
    K="$OUT/kw-$$.log"; touch "$OUT/efecto-$$"
    while IFS="|" read -r b a p rb per pu; do
      : > "$K"; S_BORDES=$b S_ARCOIRIS=$a S_PARPADEO=$p; resolve; apply_bordes >/dev/null 2>&1
      for k in "OutlineRainbow $rb" "OutlineRainbowPeriod $per" "OutlineRainbowSaturation 0.55" "OutlinePulse $pu" "OutlinePulsePeriod 4" \
               "OutlinePulseMin 0.35" "AnimateInactiveOutline false"; do
        grep -qx "kw kwinrc Round-Corners $k" "$K" || { echo "$b/$a/$p: falta $k"; grep Outline "$K"; exit 1; }
      done
      for k in "${BORDE_KEYS[@]}"; do grep -q "^kw kwinrc Round-Corners $k " "$K" || { echo "$b: sin escribir $k"; exit 1; }; done
    done <<FIN
arcoiris|estatico|no|true|0|false
arcoiris|lento|no|true|20|false
arcoiris|medio|si|true|8|true
arcoiris|rapido|no|true|3|false
acento|lento|si|false|0|true
tema|estatico|no|false|0|false
#a1b2c3|rapido|si|false|0|true
FIN
    : > "$K"; S_BORDES=arcoiris; resolve; apply_bordes >/dev/null 2>&1      # arcoíris: el acento como respaldo del efecto normal
    grep -qx "kw kwinrc Round-Corners ActiveOutlineUsePalette true" "$K" || { echo "arcoíris sin acento de respaldo"; exit 1; }
    : > "$K"; APPLIED_BORDES=arcoiris S_BORDES=no; mkdir -p "$BACKUP_DIR"; apply_bordes >/dev/null 2>&1  # apagar: sin claves de Minimo
    grep -qx "kdel kwinrc Round-Corners OutlineRainbow" "$K" && grep -qx "kdel kwinrc Round-Corners OutlinePulse" "$K" || { echo "no quitó las claves"; cat "$K"; exit 1; }
    S_BORDES=no S_PARPADEO=si; ! bordes_animados || { echo "«no» no se anima"; exit 1; }
    S_BORDES=tema S_PARPADEO=si; bordes_animados || exit 1; S_PARPADEO=no; ! bordes_animados || exit 1
    S_BORDES=arcoiris; bordes_animados'
}

test_bordes_animados_cli() {  # --bordes arcoiris, --arcoiris y --parpadeo: se validan y salen en --help
  local o
  o=$(run_minimo dev --help)
  if ! { grep -q -- "--arcoiris estatico|lento|medio|rapido   --parpadeo si|no" <<<"$o" && grep -q -- "--reconstruir-efecto" <<<"$o" \
         && grep -q -- "--bordes no|tema|acento|arcoiris" <<<"$o"; }; then echo "falta en --help"; return 1; fi
  o=$(MINIMO_LANG=en run_minimo dev --help); grep -q -- "rebuild the animated-borders effect" <<<"$o" || { echo "falta en --help (en)"; return 1; }
  o=$(run_minimo dev --arcoiris loco 2>&1); grep -q "Valor no válido: loco" <<<"$o" || { echo "$o"; return 1; }
  o=$(run_minimo dev --parpadeo quizas 2>&1); grep -q "Valor no válido: quizas" <<<"$o" || { echo "$o"; return 1; }
  o=$(run_minimo dev --bordes arcoiris --arcoiris rapido --parpadeo si --bordes zz 2>&1)
  if ! grep -q "Valor no válido: zz" <<<"$o" || grep -q "Valor no válido: \(arcoiris\|rapido\|si\)" <<<"$o"; then echo "$o"; return 1; fi
  in_minimo dev '[[ -n "$(find_by_key ARCOIRIS lento)" && -n "$(find_by_key PARPADEOS si)" ]] && borde_valido arcoiris'
}

test_bordes_animados_paso() {  # el paso: arcoíris → movimiento → animación; un color → animación; «No» termina; volver
  in_minimo dev "$fake_efecto_js; $fake_anim_js"'
    ALLOW_BACK=1; so "ID=ubuntu"; XDG_SESSION_TYPE=wayland; CON="sudo kwin_wayland"
    mkdir -p "$EA_SHADERS/kwin/shaders"; echo animTime > "$EA_SHADERS/kwin/shaders/shapecorners.frag"   # ya compilado: no pregunta
    paso() { printf "%s\n" "$@" > "$OUT/in-$$"; step_bordes "" < "$OUT/in-$$" > "$OUT/paso-$$" 2>&1; }
    limpio() { sed "s/\x1b\[[0-9;]*m//g" "$OUT/paso-$$"; }
    paso 5 2 2; [[ $S_BORDES == arcoiris && $S_ARCOIRIS == lento && $S_PARPADEO == si ]] || { echo "arcoíris: $S_BORDES $S_ARCOIRIS $S_PARPADEO"; limpio; exit 1; }
    o=$(limpio)
    for s in "5   Arcoíris" "colores suaves que rodean la ventana" "Movimiento del arcoíris" "1   Estático" "2   Lento" "una vuelta cada 20 s" \
             "3   Medio" "una vuelta cada 8 s" "4   Rápido" "una vuelta cada 3 s" "Animación del borde" "1   Fijo" "2   Parpadeo suave" \
             "se enciende y se apaga despacio, cada 4 s" "1   No, como KDE"; do
      grep -q -- "$s" <<<"$o" || { echo "falta en la pantalla: $s"; echo "$o"; exit 1; }
    done
    S_ARCOIRIS=estatico S_PARPADEO=no; paso 3 ""; [[ $S_BORDES == acento && $S_PARPADEO == no ]] || { echo "acento: $S_BORDES $S_PARPADEO"; exit 1; }
    ! grep -q "Movimiento del arcoíris" "$OUT/paso-$$" && grep -q "Animación del borde" "$OUT/paso-$$" || { echo "un color no pregunta el movimiento"; exit 1; }
    paso 1; [[ $S_BORDES == no ]] && ! grep -q "Animación del borde" "$OUT/paso-$$" || { echo "«No» siguió preguntando"; exit 1; }
    paso 5 0 2 2; [[ $S_BORDES == tema && $S_PARPADEO == si ]] || { echo "volver desde el movimiento: $S_BORDES $S_PARPADEO"; exit 1; }
    paso 5 1 0 2 1; [[ $S_BORDES == tema && $S_PARPADEO == no ]] || { echo "volver desde la animación: $S_BORDES $S_PARPADEO"; exit 1; }
    [[ ! -s "$L" ]] || { echo "ejecutó algo"; cat "$L"; exit 1; }'
}

test_bordes_animados_deteccion() {  # la versión de Minimo se reconoce por «animTime»; la del PPA, no
  in_minimo dev "$fake_efecto_js; $fake_anim_js"'
    ! efecto_animado || { echo "sin efecto"; exit 1; }
    mkdir -p "$EA_SHADERS/kwin/shaders" "$EA_SHADERS/kwin-x11/shaders"
    echo "uniform float outlineThickness;" > "$EA_SHADERS/kwin/shaders/shapecorners.frag"; ! efecto_animado || { echo "PPA tomado por animado"; exit 1; }
    echo "uniform float animTime;" > "$EA_SHADERS/kwin-x11/shaders/shapecorners_core.frag"; efecto_animado || { echo "X11 animado no detectado"; exit 1; }
    rm "$EA_SHADERS/kwin-x11/shaders/shapecorners_core.frag"; echo "uniform float animTime;" >> "$EA_SHADERS/kwin/shaders/shapecorners.frag"
    efecto_animado || { echo "Wayland animado no detectado"; exit 1; }
    grep -q "^uniform float animTime;" <(payload minimo-animado.patch | sed -n "s/^+//p") || { echo "el parche no define animTime"; exit 1; }'
}

test_bordes_animados_plan() {  # los comandos exactos: Kubuntu Wayland/X11 (quitando el PPA), Fedora y Arch
  in_minimo dev "$fake_efecto_js; $fake_anim_js"'
    S="~/.cache/minimo/efecto-bordes/src"; R="https://github.com/matinlotfali/KDE-Rounded-Corners.git"; C=ad2247d8aff70db42d6485ffa767172db565bec1
    FIN="git clone -q $R $S;git -C $S checkout -q -f $C;git -C $S clean -q -f -d -x;git -C $S apply ~/.cache/minimo/efecto-bordes/minimo-animado.patch"
    CM="cmake -S $S -B $S/build -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_BUILD_TYPE=Release"; B="cmake --build $S/build -j;sudo cmake --install $S/build"
    APT="sudo apt install -y git cmake g++ make extra-cmake-modules kwin-dev qt6-base-private-dev qt6-base-dev-tools libkf6kcmutils-dev libdrm-dev gettext"
    DNF="sudo dnf install -y git cmake gcc-c++ make extra-cmake-modules kwin-devel kf6-kconfigwidgets-devel libepoxy-devel kf6-kcmutils-devel kf6-ki18n-devel qt6-qtbase-private-devel wayland-devel libdrm-devel"
    PAC="sudo pacman -S --needed --noconfirm git cmake extra-cmake-modules base-devel vulkan-headers"
    while IFS="|" read -r os ses con sin pkgs want; do
      so "$os"; XDG_SESSION_TYPE=$ses CON=$con SIN=$sin PKGS=$pkgs; efecto_animado_plan
      got=$(IFS=";"; echo "${EA_CMDS[*]}")
      [[ $EA_TIPO == sudo && "$got" == "$want" ]] || { printf "%s/%s: %s\n[%s]\nquería:\n[%s]\n" "$os" "$ses" "$EA_TIPO" "$got" "$want"; exit 1; }
    done <<LISTA
ID=kubuntu\nID_LIKE=ubuntu debian|wayland|sudo dpkg-query||kwin-effect-roundcorners|sudo apt remove -y kwin-effect-roundcorners;$APT;$FIN;$CM;$B
ID=kubuntu\nID_LIKE=ubuntu debian|x11|sudo dpkg-query||kwin-effect-roundcorners-x11|sudo apt remove -y kwin-effect-roundcorners-x11;$APT kwin-x11-dev;$FIN;$CM -DKWIN_X11=ON;$B
ID=ubuntu|wayland|sudo dpkg-query|||$APT;$FIN;$CM;$B
ID=neon\nID_LIKE="ubuntu debian"|wayland|sudo dpkg-query||kwin-effect-roundcorners-neon|sudo apt remove -y kwin-effect-roundcorners-neon;$APT;$FIN;$CM;$B
ID=fedora|wayland|sudo rpm|dpkg-query|kwin-effect-roundcorners|sudo rpm -e kwin-effect-roundcorners;$DNF;$FIN;$CM;$B
ID=fedora|x11|sudo rpm|dpkg-query||$DNF kwin-x11-devel;$FIN;$CM -DKWIN_X11=ON;$B
ID=arch|wayland|sudo pacman|dpkg-query rpm|kwin-effect-rounded-corners-git|sudo pacman -R --noconfirm kwin-effect-rounded-corners-git;$PAC;$FIN;$CM;$B
ID=endeavouros\nID_LIKE=arch|x11|sudo pacman|dpkg-query rpm||$PAC kwin-x11;$FIN;$CM -DKWIN_X11=ON;$B
LISTA
    mkdir -p "$EA_DIR/src/.git"; so "ID=ubuntu"; XDG_SESSION_TYPE=wayland CON="sudo dpkg-query" SIN="" PKGS=""; efecto_animado_plan   # ya clonado
    [[ "${EA_CMDS[1]}" == "git -C $S checkout -q -f $C" ]] || { echo "volvió a clonar: ${EA_CMDS[1]}"; exit 1; }
    SIN="sudo"; efecto_animado_plan; [[ $EA_TIPO == sin-sudo ]] || { echo "sin sudo: $EA_TIPO"; exit 1; }
    so "ID=opensuse-tumbleweed"; SIN=""; efecto_animado_plan; [[ $EA_TIPO == enlace ]] || { echo "otra: $EA_TIPO"; exit 1; }'
}

test_bordes_animados_pregunta() {  # [s/N]: no = nada se ejecuta; sí = esos comandos en orden; si falla, sigue y guarda la elección
  in_minimo dev "$fake_efecto_js; $fake_anim_js"'
    ALLOW_BACK=1; so "ID=kubuntu\nID_LIKE=ubuntu debian"; XDG_SESSION_TYPE=wayland; CON="sudo dpkg-query kwin_wayland"; PKGS=kwin-effect-roundcorners
    paso() { printf "%s\n" "$@" > "$OUT/in-$$"; step_bordes "" < "$OUT/in-$$" > "$OUT/paso-$$" 2>&1; }
    limpio() { sed "s/\x1b\[[0-9;]*m//g" "$OUT/paso-$$"; }
    for r in n ""; do
      : > "$L"; paso 5 1 1 "$r" ""; o=$(limpio)
      grep -q "Para el arcoíris y el parpadeo, Minimo compila su propia versión del efecto. Se ejecutará:" <<<"$o" \
        && grep -q "sudo apt remove -y kwin-effect-roundcorners" <<<"$o" && grep -q "sudo cmake --install ~/.cache/minimo/efecto-bordes/src/build" <<<"$o" \
        && grep -q "¿Continuar? Te pedirá tu contraseña. \[s/N\]" <<<"$o" || { echo "sin pregunta: $o"; exit 1; }
      [[ ! -s "$L" && $S_BORDES == arcoiris ]] || { echo "«$r»: ejecutó algo o perdió la elección"; cat "$L"; exit 1; }
      grep -q "no se compila. Tu elección queda guardada" <<<"$o" || { echo "$o"; exit 1; }
    done
    : > "$L"; paso 3 2 s ""; o=$(limpio)                                    # sí (acento con parpadeo)
    S="$HOME/.cache/minimo/efecto-bordes/src"
    want="sudo apt remove -y kwin-effect-roundcorners
sudo apt install -y git cmake g++ make extra-cmake-modules kwin-dev qt6-base-private-dev qt6-base-dev-tools libkf6kcmutils-dev libdrm-dev gettext
git clone -q https://github.com/matinlotfali/KDE-Rounded-Corners.git $S
git -C $S checkout -q -f ad2247d8aff70db42d6485ffa767172db565bec1
git -C $S clean -q -f -d -x
git -C $S apply $HOME/.cache/minimo/efecto-bordes/minimo-animado.patch
cmake -S $S -B $S/build -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_BUILD_TYPE=Release
cmake --build $S/build -j
sudo cmake --install $S/build"
    [[ "$(cat "$L")" == "$want" ]] || { echo "comandos:"; cat "$L"; exit 1; }
    grep -q "Efecto instalado." <<<"$o" && [[ $S_BORDES == acento && $S_PARPADEO == si ]] || { echo "$o"; exit 1; }
    cmp -s "$EA_DIR/minimo-animado.patch" "$ROOT/assets/rounded-corners/minimo-animado.patch" || { echo "parche distinto"; exit 1; }
    grep -qx "KWIN=6.4.5" "$EA_CONF" && grep -qx "COMMIT=ad2247d8aff70db42d6485ffa767172db565bec1" "$EA_CONF" || { echo "conf:"; cat "$EA_CONF"; exit 1; }
    : > "$L"; paso 5 1 2; ! grep -q "Continuar" "$OUT/paso-$$" && [[ ! -s "$L" ]] || { echo "preguntó con el efecto ya compilado"; exit 1; }
    rm -rf "$EA_SHADERS/kwin"; FALLA="--build"; : > "$L"; paso 5 4 1 s ""; rc=$?; o=$(limpio)   # falla: aviso, sigue, la elección queda
    [[ $rc -eq 0 && $S_BORDES == arcoiris && $S_ARCOIRIS == rapido ]] && grep -q "No se pudo compilar o instalar el efecto (falló: cmake --build" <<<"$o" \
      && ! grep -q "cmake --install" "$L" || { echo "fallo: $o"; cat "$L"; exit 1; }
    FALLA=""; : > "$L"; paso 2 1; [[ ! -s "$L" ]] && ! grep -q "Continuar" "$OUT/paso-$$" || { echo "sin animación no hace falta compilar"; exit 1; }'
}

test_bordes_animados_sin_tty() {  # sin pantalla: compila solo con --instalar-efecto; si no, aviso y borde fijo
  in_minimo dev "$fake_temas_js; $fake_efecto_js; $fake_anim_js"'
    so "ID=ubuntu"; XDG_SESSION_TYPE=wayland; CON="sudo dpkg-query kwin_wayland"; touch "$OUT/efecto-$$"
    S_BORDES=arcoiris S_ARCOIRIS=medio; resolve; o=$(apply_bordes 2>&1)
    [[ ! -s "$L" ]] && grep -q "bash minimo.sh --reconstruir-efecto" <<<"$o" && [[ ! -e "$HOME/.config/autostart/minimo-efecto-bordes.desktop" ]] \
      || { echo "sin la opción: $o"; cat "$L"; exit 1; }
    INSTALAR_EFECTO=1; o=$(apply_bordes 2>&1); grep -q "sudo cmake --install" "$L" && efecto_animado || { echo "con la opción: $o"; exit 1; }
    a="$HOME/.config/autostart/minimo-efecto-bordes.desktop"
    grep -qx "X-Minimo=1" "$a" && grep -q "^Exec=sh \"$D/minimo/efecto-vigia.sh\"" "$a" && [[ -x "$D/minimo/efecto-vigia.sh" ]] || { echo "sin aviso al iniciar sesión"; exit 1; }
    S_BORDES=tema S_PARPADEO=no; resolve; apply_bordes >/dev/null 2>&1; [[ ! -e "$a" ]] || { echo "el aviso quedó sin animación"; exit 1; }'
}

test_bordes_animados_reconstruir() {  # --reconstruir-efecto: pregunta (o --si), compila de nuevo y anota la versión de KWin
  local o; o=$(run_minimo dev --reconstruir-efecto 2>&1) || { echo "$o"; return 1; }
  if grep -q "Opción desconocida" <<<"$o"; then echo "$o"; return 1; fi
  in_minimo dev "$fake_efecto_js; $fake_anim_js"'
    so "ID=fedora"; XDG_SESSION_TYPE=wayland; CON="sudo rpm kwin_wayland"; SIN=dpkg-query
    INTERACTIVE=0 YES=0; o=$(reconstruir_efecto 2>&1); [[ ! -s "$L" ]] && grep -q "añade --si" <<<"$o" || { echo "sin --si: $o"; exit 1; }
    INTERACTIVE=1; o=$(reconstruir_efecto <<<"n" 2>&1); [[ ! -s "$L" ]] && grep -q "volverá a compilar" <<<"$o" && grep -q "sudo dnf install -y git" <<<"$o" \
      || { echo "dijo que no: $o"; cat "$L"; exit 1; }
    reconstruir_efecto <<<"s" > "$OUT/r-$$" 2>&1; grep -q "Listo. Cierra sesión" "$OUT/r-$$" && [[ $(tail -n1 "$L") == "sudo cmake --install "* ]] \
      && grep -qx "KWIN=6.4.5" "$EA_CONF" || { cat "$OUT/r-$$" "$L"; exit 1; }
    : > "$L"; INTERACTIVE=0 YES=1; kwin_wayland() { echo "kwin 6.5.0"; }; reconstruir_efecto >/dev/null 2>&1
    grep -q "^sudo dnf install" "$L" && grep -qx "KWIN=6.5.0" "$EA_CONF" || { echo "con --si"; cat "$L"; exit 1; }
    FALLA="--install"; : > "$L"; reconstruir_efecto > "$OUT/r-$$" 2>&1 || { echo "se detuvo"; exit 1; }
    grep -q "No se pudo compilar" "$OUT/r-$$" && ! grep -q "Listo" "$OUT/r-$$" || { cat "$OUT/r-$$"; exit 1; }'
}

test_bordes_animados_aviso_version() {  # al iniciar sesión: avisa solo si KWin cambió de versión
  local d; d=$(mktemp -d "$WORK/vigia.XXXXXX"); mkdir -p "$d/bin" "$d/home/.config/minimo"
  in_minimo dev "resolve; efecto_vigia true; cat \"\$D/minimo/efecto-vigia.sh\"" > "$d/vigia.sh" || return 1
  grep -q '^lang="es"' "$d/vigia.sh" || { echo "sin idioma"; return 1; }
  printf '#!/bin/sh\necho "kwin 6.5.0"\n' > "$d/bin/kwin_wayland"; printf '#!/bin/sh\nprintf "%%s|" "$@" > "%s/aviso"\n' "$d" > "$d/bin/notify-send"
  chmod +x "$d/bin/"*
  v() { rm -f "$d/aviso"; env -i HOME="$d/home" PATH="$d/bin:/usr/bin:/bin" XDG_SESSION_TYPE=wayland sh "$d/vigia.sh"; }
  printf 'KWIN=6.5.0\n' > "$d/home/.config/minimo/efecto-bordes.conf"; v || return 1; if [[ -e "$d/aviso" ]]; then echo "avisó sin cambio"; return 1; fi
  printf 'KWIN=6.4.5\n' > "$d/home/.config/minimo/efecto-bordes.conf"; v
  if ! { grep -q "Plasma se actualizó (KWin 6.4.5 → 6.5.0)" "$d/aviso" && grep -q "bash minimo.sh --reconstruir-efecto" "$d/aviso"; }; then
    echo "sin aviso"; cat "$d/aviso"; return 1
  fi
  rm "$d/home/.config/minimo/efecto-bordes.conf"; v || return 1; if [[ -e "$d/aviso" ]]; then echo "avisó sin efecto de Minimo"; return 1; fi
}

test_bordes_animados_restaurar() {  # Restaurar y de fábrica: quitan el aviso y muestran (sin ejecutar) cómo desinstalar
  in_minimo dev "$fake_temas_js; $fake_efecto_js; $fake_anim_js"'
    shell_stop() { :; }; shell_start() { :; }; systemctl() { :; }; fondo_vigia() { :; }; dolphin_fast() { :; }; bashrc_block() { :; }
    remove_entornos() { :; }; fc-cache() { :; }
    resolve; efecto_vigia true; mkdir -p "$EA_DIR/src/build" "$BACKUP_DIR"; : > "$BACKUP_DIR/.archivos"; echo /usr/lib/x.so > "$EA_DIR/src/build/install_manifest.txt"
    o=$(do_restore 2>&1)
    grep -qF "sudo xargs rm -f < ~/.cache/minimo/efecto-bordes/src/build/install_manifest.txt" <<<"$o" || { echo "$o"; exit 1; }
    [[ ! -s "$L" && ! -e "$HOME/.config/autostart/minimo-efecto-bordes.desktop" ]] || { echo "ejecutó algo o quedó el aviso"; cat "$L"; exit 1; }
    [[ -f "$EA_DIR/src/build/install_manifest.txt" ]] || { echo "borró la lista de archivos instalados"; exit 1; }
    grep -q "efecto_vigia false" <<<"$(declare -f do_factory)" && grep -q "efecto_nota_desinstalar" <<<"$(declare -f do_factory)" || exit 1'
}

test_bordes_animados_parche_en_bundle() {  # el parche viaja en dist/minimo.sh sin cambiar un byte
  in_minimo bundle 'payload minimo-animado.patch' | cmp - "$ROOT/assets/rounded-corners/minimo-animado.patch"
}

# --- Ícono del menú: logo, gato e imágenes PNG ----------------------------------------------------
test_menu_iconos_opciones() {  # logo de la distro, gato y una opción por PNG; las formas viejas ya no están
  local want got f w h
  want=$(printf '%s\n' distro gato; cd "$ROOT/assets/icons/menu" && for f in *.png; do echo "${f%.png}"; done | LC_ALL=C sort)
  got=$(in_minimo dev 'for x in "${LAUNCHERS[@]}"; do echo "${x%%|*}"; done')   # mismo orden que los archivos (C)
  [[ "$got" == "$want" ]] || { diff <(echo "$want") <(echo "$got"); return 1; }
  in_minimo dev '[[ $S_ICONO == distro && ${RECOMENDADO[LAUNCHERS]} == distro ]] || { echo "predeterminado: $S_ICONO"; exit 1; }
    for k in terminal hexagono montana orbita rombo cuadricula; do [[ -z "$(find_by_key LAUNCHERS $k)" ]] || { echo "sigue: $k"; exit 1; }; done
    [[ "$(name_of LAUNCHERS mint-colot)" == "Mint (color)" && "$(name_of LAUNCHERS opensuce)" == openSUSE && "$(name_of LAUNCHERS redhat)" == "Red Hat" ]] || exit 1
    MINIMO_LANG=en UI=en; [[ "$(name_of LAUNCHERS arch-color)" == "Arch (colour)" && "$(name_of LAUNCHERS nube-linux)" == "Linux cloud" ]] || exit 1' || return 1
  for f in "$ROOT"/assets/icons/menu/*.png; do   # PNG de verdad, cuadrado y de 512 px como mucho
    [[ "$(head -c 8 "$f" | od -An -tx1 | tr -d ' \n')" == 89504e470d0a1a0a ]] || { echo "no es PNG: $f"; return 1; }
    w=$(od -An -tu1 -j16 -N4 "$f" | awk '{ print $1*16777216 + $2*65536 + $3*256 + $4 }')
    h=$(od -An -tu1 -j20 -N4 "$f" | awk '{ print $1*16777216 + $2*65536 + $3*256 + $4 }')
    [[ $w -eq $h && $w -le 512 && $w -ge 64 ]] || { echo "$f: ${w}x$h"; return 1; }
  done
  ! ls "$ROOT"/assets/icons/{terminal,hexagono,montana,orbita,rombo}.svg 2>/dev/null || { echo "quedaron SVG sin uso"; return 1; }
}

test_menu_iconos_png_en_bundle() {  # los PNG viajan en base64 dentro de dist/minimo.sh y salen idénticos
  grep -q "^base64 -d <<'MINIMO_EOF'$" "$BUNDLE" || { echo "sin base64"; return 1; }
  in_minimo bundle 'for f in "$ROOT"/assets/icons/menu/*.png; do payload "menu-${f##*/}" | cmp - "$f" || exit 1; done'
}

test_menu_iconos_instala_png() {  # va a hicolor/256x256/apps con nombre nuevo; el anterior se borra
  in_minimo dev '
    S_ICONO=ubuntu-color; resolve; icono_png; a=$LAUNCHER_ICON
    dir="$D/icons/hicolor/256x256/apps"
    if [[ -f /usr/share/icons/hicolor/index.theme ]]; then [[ $a == minimo-menu-ubuntu-color-* && -f "$dir/$a.png" ]] || { echo "nombre: $a"; exit 1; }
      cmp -s "$dir/$a.png" "$ROOT/assets/icons/menu/ubuntu-color.png" || { echo "PNG distinto"; exit 1; }
    else [[ $a == "$dir"/minimo-menu-ubuntu-color-*.png && -f $a ]] || { echo "sin índice de hicolor: $a"; exit 1; }; fi
    grep -q "icono_png" <<<"$(declare -f apply_files)" && grep -q "256x256/apps/\"minimo-menu-\*" <<<"$(declare -f apply_files)" || { echo "apply_files"; exit 1; }
    grep -q "256x256/apps" <<<"$(declare -f do_factory; declare -f remove_minimo_files)" || { echo "no se quitan al restaurar"; exit 1; }'
}

test_menu_iconos_migracion() {  # configuraciones con un ícono quitado pasan al logo de la distribución
  in_minimo dev '
    for v in terminal hexagono montana orbita rombo cuadricula; do
      mkdir -p "$CONF_DIR"; printf "ICONO=%s\n" "$v" > "$STATE"; S_ICONO=gato; load_state
      [[ $S_ICONO == distro ]] || { echo "$v → $S_ICONO"; exit 1; }
    done
    for v in gato arch-color zorin distro; do printf "ICONO=%s\n" "$v" > "$STATE"; S_ICONO=x; load_state; [[ $S_ICONO == "$v" ]] || { echo "$v → $S_ICONO"; exit 1; }; done
    printf "ICONO=\$(rm -rf ~)\n" > "$STATE"; S_ICONO=gato; load_state; [[ $S_ICONO == gato ]] || exit 1' || return 1
  local o
  o=$(run_minimo dev --icono montana 2>&1); grep -q "«montana» ya no está entre los íconos del menú; se usa el logo de tu distribución." <<<"$o" || { echo "$o"; return 1; }
  o=$(run_minimo dev --icono zz 2>&1); grep -q "Valor no válido: zz" <<<"$o" || { echo "$o"; return 1; }
  o=$(run_minimo dev --help); grep -q -- "--icono distro|gato|una imagen: arch, arch-color" <<<"$o" || { echo "falta en --help"; return 1; }
}

test_menu_iconos_paso() {  # el paso: el gato sigue con su color; las imágenes no preguntan nada más
  in_minimo dev '
    ALLOW_BACK=1; header() { :; }
    paso() { printf "%s\n" "$@" > "$OUT/in-$$"; step_icono "" < "$OUT/in-$$" > "$OUT/paso-$$" 2>&1; }
    paso 2 3; [[ $S_ICONO == gato && $S_GATO == negro ]] || { echo "gato: $S_ICONO $S_GATO"; exit 1; }
    paso 4; [[ $S_ICONO == arch-color ]] && ! grep -q "Color del gato" "$OUT/paso-$$" || { echo "imagen: $S_ICONO"; exit 1; }
    paso 2 0 23; [[ $S_ICONO == zorin ]] || { echo "volver desde el color del gato: $S_ICONO"; exit 1; }
    o=$(sed "s/\x1b\[[0-9;]*m//g" "$OUT/paso-$$")
    grep -q " 1   Logo de tu distribución" <<<"$o" && grep -q "23   Zorin " <<<"$o" && grep -q "Elige 1-23" <<<"$o" || { echo "$o"; exit 1; }'
}

test_menu_iconos_blancos() {  # cada silueta negra (y solo esas) tiene su versión blanca, con el mismo alfa
  local negros blancos
  negros=$(in_minimo dev 'printf "%s\n" $SILUETAS' | LC_ALL=C sort)
  blancos=$(cd "$ROOT/assets/icons/menu/blanco" && for f in *.png; do echo "${f%.png}"; done | LC_ALL=C sort)
  [[ "$negros" == "$blancos" && $(wc -l <<<"$negros") -eq 14 ]] || { diff <(echo "$negros") <(echo "$blancos"); return 1; }
  in_minimo dev 'for k in $SILUETAS; do [[ "$(field "$(row_of LAUNCHERS "$k")" 3)" == "silueta, en blanco o negro" ]] || { echo "descripción: $k"; exit 1; }; done
    for x in "${LAUNCHERS[@]}"; do k=${x%%|*}; [[ $k == *-colo* || $k == distro || $k == gato || " $SILUETAS " == *" $k "* ]] || { echo "¿silueta? $k"; exit 1; }; done' || return 1
  command -v python3 >/dev/null || return 77
  python3 -I "$ROOT/tools/iconos_blancos.py" --comprobar   # alfa idéntico píxel a píxel, todo lo visible en blanco
}

test_menu_iconos_blancos_en_bundle() {  # viajan en base64 y salen idénticos
  in_minimo bundle 'for f in "$ROOT"/assets/icons/menu/blanco/*.png; do payload "menu-blanco-${f##*/}" | cmp - "$f" || exit 1; done'
}

test_menu_iconos_color_automatico() {  # Automático: blanco en oscuro, negro en claro; al cambiar de modo se rehace
  in_minimo dev '
    dir="$D/icons/hicolor/256x256/apps"; M="$ROOT/assets/icons/menu"
    usa() { local f; f=$(ls "$dir"/minimo-menu-*.png); [[ $(wc -l <<<"$f") -eq 1 ]] || { echo "quedaron varios: $f"; exit 1; }; cmp -s "$f" "$1" || { echo "esperaba $1, hay $f"; exit 1; }; }
    S_ICONO=debian S_GATO=auto S_MODO=oscuro; resolve; apply_files; usa "$M/blanco/debian.png"
    [[ $LAUNCHER_ICON == minimo-menu-debian-blanco-* || $LAUNCHER_ICON == "$dir"/minimo-menu-debian-blanco-* ]] || { echo "nombre: $LAUNCHER_ICON"; exit 1; }
    oscuro=$LAUNCHER_ICON; sleep 1
    S_MODO=claro; resolve; apply_files; usa "$M/debian.png"
    [[ $LAUNCHER_ICON != "$oscuro" && $LAUNCHER_ICON == *minimo-menu-debian-negro-* ]] || { echo "no cambió: $LAUNCHER_ICON"; exit 1; }
    kickoff_js | grep -qF "\"$LAUNCHER_ICON\"" || { echo "el menú no recibe el ícono nuevo"; exit 1; }
    S_GATO=blanco; resolve; rm -f "$dir"/minimo-menu-*; icono_png; usa "$M/blanco/debian.png"   # fijo, aunque el modo sea claro
    S_GATO=negro S_MODO=oscuro; resolve; rm -f "$dir"/minimo-menu-*; icono_png; usa "$M/debian.png"
    S_ICONO=ubuntu-color S_GATO=blanco; resolve; rm -f "$dir"/minimo-menu-*; icono_png; usa "$M/ubuntu-color.png"   # a color: tal cual
    [[ $LAUNCHER_ICON == *minimo-menu-ubuntu-color-[0-9]* ]] || { echo "a color con tinta: $LAUNCHER_ICON"; exit 1; }
    grep -q "apply_files" <<<"$(declare -f apply_all)" || { echo "Reconfigurar no rehace el ícono"; exit 1; }'
}

test_menu_iconos_color_paso() {  # «Color del ícono» como el del gato; los de color no lo preguntan
  in_minimo dev '
    ALLOW_BACK=1; header() { :; }
    paso() { printf "%s\n" "$@" > "$OUT/in-$$"; step_icono "" < "$OUT/in-$$" > "$OUT/paso-$$" 2>&1; }
    paso 5 2; [[ $S_ICONO == debian && $S_GATO == blanco ]] || { echo "debian: $S_ICONO $S_GATO"; exit 1; }
    o=$(sed "s/\x1b\[[0-9;]*m//g" "$OUT/paso-$$")
    grep -q "Color del ícono" <<<"$o" && grep -q " 1   Automático " <<<"$o" && grep -q "recomendado" <<<"$o" \
      && grep -q " 2   Blanco " <<<"$o" && grep -q " 3   Negro " <<<"$o" || { echo "$o"; exit 1; }
    grep -q "silueta, en blanco o negro" <<<"$o" || { echo "sin descripción nueva"; exit 1; }
    paso 22 3; [[ $S_ICONO == windows-color ]] && ! grep -q "Color del ícono" "$OUT/paso-$$" || { echo "a color preguntó"; exit 1; }
    paso 5 0 23 3; [[ $S_ICONO == zorin && $S_GATO == negro ]] || { echo "volver: $S_ICONO $S_GATO"; exit 1; }
    S_ICONO=debian S_GATO=auto; [[ "$(summary_val 12)" == "Debian · automático" ]] || { echo "Reconfigurar: $(summary_val 12)"; exit 1; }
    S_ICONO=arch-color; [[ "$(summary_val 12)" == "Arch (color)" ]] || { echo "color: $(summary_val 12)"; exit 1; }
    MINIMO_LANG=en UI=en; S_ICONO=debian; [[ "$(summary_val 12)" == "Debian · automatic" ]] || { echo "en: $(summary_val 12)"; exit 1; }' || return 1
  local o   # línea de comandos: --color-icono nuevo y --gato de antes
  o=$(run_minimo dev --icono debian --color-icono rosa 2>&1); grep -q "Valor no válido: rosa" <<<"$o" || { echo "$o"; return 1; }
  in_minimo dev 'set -- --color-icono automatico; [[ "$1" == --color-icono ]]' || return 1
  o=$(run_minimo dev --help); grep -q -- "--color-icono automatico|blanco|negro" <<<"$o" || { echo "falta en --help"; return 1; }
  grep -q -- '--gato|--color-icono) \[\[ "${2:-}" == automatico \]\] && set -- "$1" auto' "$ROOT/lib/cli.sh" || { echo "«automatico» no pasa a auto"; return 1; }
}

# --- Seguridad -------------------------------------------------------------------------------
test_seguridad_descargas_fijadas() {  # todo se baja de un commit o versión fija, con sha256, y por un solo camino
  in_minimo dev '
    for k in "${!DESCARGAS[@]}"; do
      read -r u h <<<"${DESCARGAS[$k]}"
      [[ "$h" =~ ^[0-9a-f]{64}$ ]] || { echo "$k: sin sha256"; exit 1; }
      [[ "$u" == https://* && "$u" != *refs/heads* && "$u" != */latest/* && "$u" != */main/* && "$u" != */master/* ]] \
        || { echo "$k: no está fijada: $u"; exit 1; }
      [[ "$u" =~ /[0-9a-f]{40}(/|$) || "$u" =~ /releases/download/[0-9][0-9.]*/ ]] || { echo "$k: sin commit ni versión: $u"; exit 1; }
    done
    for k in orchis graphite gently colloid tela kora papirus papirus-folders jost mononoki fastfetch-amd64 fastfetch-aarch64; do
      [[ -n "${DESCARGAS[$k]:-}" ]] || { echo "falta $k"; exit 1; }
    done' || return 1
  # nadie más descarga: fetch solo se usa dentro de descargar()
  local otros; otros=$(grep -rnE '(^|[^_a-z])fetch +"' "$ROOT/lib" | grep -v '^[^:]*lib/descargas.sh:' || true)
  [[ -z "$otros" ]] || { echo "descargas sin fijar: $otros"; return 1; }
  ! grep -rnE 'curl |wget |git clone' "$ROOT/lib" | grep -vE 'lib/core.sh:.*fetch\(\)|EA_CMDS|git clone -q \$EA_REPO' || { echo "otra forma de descargar"; return 1; }
}

test_seguridad_descargar_comprueba_huella() {  # huella distinta o sin herramienta: se borra y falla
  in_minimo dev '
    fetch() { printf "contenido" > "$2"; }
    h=$(printf "contenido" | sha256sum | cut -d" " -f1)
    DESCARGAS[prueba]="https://example.invalid/a $h"; descargar prueba "$OUT/ok-$$" && [[ "$(cat "$OUT/ok-$$")" == contenido ]] || { echo "no aceptó la buena"; exit 1; }
    DESCARGAS[prueba]="https://example.invalid/a $(printf %064d 0)"
    ! descargar prueba "$OUT/mala-$$" >/dev/null 2>&1 && [[ ! -e "$OUT/mala-$$" && ! -e "$OUT/mala-$$.part" ]] || { echo "aceptó una huella distinta"; exit 1; }
    ! descargar no-existe "$OUT/x-$$" && [[ ! -e "$OUT/x-$$" ]] || { echo "clave desconocida"; exit 1; }
    fetch() { printf "a medias" > "$2"; return 1; }; DESCARGAS[prueba]="https://example.invalid/a $h"
    ! descargar prueba "$OUT/f-$$" && [[ ! -e "$OUT/f-$$.part" && ! -e "$OUT/f-$$" ]] || { echo "quedó la descarga fallida"; exit 1; }'
}

test_seguridad_sudo_comprobado() {  # apt se simula antes de quitar; cmake --install no pisa archivos de otro paquete
  in_minimo dev "$fake_efecto_js; $fake_anim_js"'
    so "ID=kubuntu\nID_LIKE=ubuntu debian"; XDG_SESSION_TYPE=wayland; CON="sudo dpkg-query kwin_wayland"; PKGS=kwin-effect-roundcorners
    efecto_animado_plan
    ARRASTRA="kubuntu-desktop"; o=$(efecto_animado_instalar 2>&1 || true)                 # apt quitaría otro paquete: nada
    [[ ! -s "$L" ]] && grep -q "también quitaría: kubuntu-desktop. No se quita nada" <<<"$o" || { echo "apt: $o"; cat "$L"; exit 1; }
    ARRASTRA=""; QUITA_AL_INSTALAR="plasma-workspace"; : > "$L"; o=$(efecto_animado_instalar 2>&1 || true)   # instalar quitaría algo
    grep -q "quitaría: plasma-workspace. No se instala nada" <<<"$o" && ! grep -q "^sudo apt install" "$L" || { echo "apt install: $o"; cat "$L"; exit 1; }
    QUITA_AL_INSTALAR=""; : > "$L"; DUENO="/usr/share/kwin/shaders/shapecorners.frag"
    mkdir -p "$OUT/raiz-$$"; o=$(efecto_animado_instalar 2>&1 || true)                      # el archivo existe y es de un paquete
    if [[ -e /usr/share/kwin/shaders/shapecorners.frag ]]; then
      grep -q "reemplazaría archivos de otro paquete: /usr/share/kwin/shaders/shapecorners.frag" <<<"$o" && ! grep -q "^sudo cmake --install" "$L" \
        || { echo "dueño: $o"; cat "$L"; exit 1; }
    fi
    efecto_dueno() { [[ "$1" == /usr/share/kwin/shaders/shapecorners.frag ]]; }; [[ -e /usr/share/kwin/shaders/shapecorners.frag ]] || efecto_dueno() { return 1; }
    : > "$L"; FUERA_USR=1; o=$(efecto_animado_instalar 2>&1 || true)
    grep -q "/etc/x (fuera de /usr)" <<<"$o" && ! grep -q "^sudo cmake --install" "$L" && grep -q "^sudo apt remove" "$L" || { echo "fuera de /usr: $o"; cat "$L"; exit 1; }
    : > "$L"; FUERA_USR=""; SIN_PRUEBA=1; o=$(efecto_animado_instalar 2>&1 || true)
    grep -q "No pude preparar la lista de archivos" <<<"$o" && ! grep -q "^sudo cmake --install" "$L" || { echo "sin prueba: $o"; exit 1; }
    : > "$L"; SIN_PRUEBA=""; efecto_dueno() { return 1; }; efecto_animado_instalar >/dev/null 2>&1 && [[ $(tail -n1 "$L") == "sudo cmake --install "* ]] || { echo "camino bueno"; cat "$L"; exit 1; }
    [[ ! -e "$EA_DIR/prueba-instalacion" ]] || { echo "quedó la instalación de prueba"; exit 1; }
    so "ID=fedora"; CON="sudo rpm kwin_wayland"; SIN=dpkg-query; efecto_animado_plan
    [[ "${EA_CMDS[0]}" == "sudo rpm -e kwin-effect-roundcorners" ]] || { echo "fedora: ${EA_CMDS[0]}"; exit 1; }
    for c in "${EA_CMDS[@]}"; do [[ "$c" != *"dnf remove"* && "$c" != *"pacman -R"*" -c"* && "$c" != *"-Rs"* ]] || { echo "quita de más: $c"; exit 1; }; done'
}

test_seguridad_root() {  # como root (o con sudo) se niega antes de tocar nada
  if ! command -v unshare >/dev/null || ! unshare -r true 2>/dev/null; then echo "sin unshare -r"; return 77; fi
  local h="$WORK/home-root" o rc; mkdir -p "$h"
  o=$(unshare -r env -i HOME="$h" PATH="$STUBS:/usr/bin:/bin" MINIMO_LANG=es bash "$BUNDLE" --restaurar 2>&1); rc=$?
  if [[ $rc -ne 1 ]] || ! grep -q "no como root" <<<"$o"; then echo "rc=$rc $o"; return 1; fi
  [[ -z "$(ls -A "$h")" ]] || { echo "tocó el HOME"; ls -A "$h"; return 1; }
  o=$(unshare -r env -i HOME="$h" PATH="$STUBS:/usr/bin:/bin" MINIMO_LANG=es bash "$BUNDLE" --si 2>&1); rc=$?
  [[ $rc -eq 1 && -z "$(ls -A "$h")" ]] || { echo "instalar como root: $o"; return 1; }
}

test_seguridad_borrados_acotados() {  # una ruta vacía nunca borra ni mueve ~/.local/share entero
  in_minimo dev '
    mkdir -p "$D/mio"; echo x > "$D/mio/a"
    tema_archivos() { printf "%s\n" "" "/" ".." "../.." "plasma/desktoptheme/minimo-orchis"; }
    mkdir -p "$D/plasma/desktoptheme/minimo-orchis"
    tema_quitar
    [[ -f "$D/mio/a" && ! -e "$D/plasma/desktoptheme/minimo-orchis" ]] || { echo "tema_quitar se salió"; exit 1; }
    [[ -n "$(declare -f do_factory | grep "!= \*..\*")" ]] || { echo "do_factory sin guarda"; exit 1; }'
}

test_seguridad_trampa_al_cortar() {  # Ctrl-C a mitad: Plasma vuelve a arrancar y se dice cómo seguir
  local o
  o=$(in_minimo dev '
    shell_stop; echo "parado=$SHELL_PARADO"
    APLICANDO=apply_tema
    kill -INT $$; sleep 1; echo "no debería llegar"' 2>&1)
  if ! grep -q "parado=1" <<<"$o" || grep -q "no debería llegar" <<<"$o"; then echo "$o"; return 1; fi
  if ! grep -q "Minimo se detuvo a mitad (en «apply_tema»)" <<<"$o" || ! grep -q "bash minimo.sh --restaurar" <<<"$o"; then echo "sin aviso: $o"; return 1; fi
  o=$(in_minimo dev 'systemctl() { echo "systemctl $*"; }; kstart() { echo "kstart $*"; }; sleep() { :; }; shell_stop >/dev/null; APLICANDO=restaurar; exit 1' 2>&1)
  if ! grep -q "systemctl --user start plasma-plasmashell" <<<"$o" || ! grep -q "terminar de restaurar" <<<"$o"; then echo "restaurar: $o"; return 1; fi
  o=$(in_minimo dev 'systemctl() { echo "systemctl $*"; }; sleep() { :; }; KGA_PARADO=1; APLICANDO=fabrica; FABRICA_BK="$HOME/kde-respaldo-x"; exit 1' 2>&1)
  if ! grep -q "systemctl --user start plasma-kglobalaccel" <<<"$o" \
     || ! grep -q "Restablecer se detuvo a mitad. Lo que ya se movió está en: .*kde-respaldo-x" <<<"$o"; then echo "fábrica: $o"; return 1; fi
  o=$(in_minimo dev 'APLICANDO=""; exit 0' 2>&1); [[ -z "$o" ]] || { echo "avisó sin estar aplicando: $o"; return 1; }
  grep -q 'APLICANDO=\$paso' "$ROOT/lib/apply/all.sh" || return 1
}

test_seguridad_restaurar_sin_copia_y_dos_veces() {  # sin copia: no hace nada; dos veces seguidas: inofensivo
  in_minimo dev '
    shell_stop() { :; }; shell_start() { :; }; systemctl() { :; }; dolphin_fast() { :; }; bashrc_block() { :; }; remove_entornos() { :; }; fc-cache() { :; }
    mkdir -p "$HOME/.config"; echo "[General]" > "$HOME/.config/kdeglobals"; antes=$(find "$HOME" | sort)
    o=$(do_restore 2>&1); grep -q "No hay copia de antes de Minimo" <<<"$o" && [[ "$(find "$HOME" | sort)" == "$antes" ]] || { echo "sin copia: $o"; exit 1; }
    backup_once; do_restore >/dev/null 2>&1; uno=$(find "$HOME" -path "$HOME/.cache" -prune -o -print | sort)
    do_restore >/dev/null 2>&1; dos=$(find "$HOME" -path "$HOME/.cache" -prune -o -print | sort)
    [[ "$uno" == "$dos" && -f "$HOME/.config/kdeglobals" ]] || { echo "la segunda restauración cambió algo"; diff <(echo "$uno") <(echo "$dos"); exit 1; }'
}

test_seguridad_carpetas_vacias() {  # restaurar quita las carpetas que Minimo creó (si quedaron vacías), no las tuyas
  in_minimo dev '
    mkdir -p "$D/konsole" "$HOME/.config/autostart"; echo mio > "$HOME/.config/autostart/mio.desktop"
    backup_once
    mkdir -p "$D/aurorae/themes" "$D/kwin/effects" "$D/sounds/otro" "$HOME/.config/systemd/user/default.target.wants"
    carpetas_vacias_quitar
    [[ ! -e "$D/aurorae" && ! -e "$D/kwin" && ! -e "$HOME/.config/systemd" ]] || { echo "quedaron carpetas vacías de Minimo"; exit 1; }
    [[ -d "$D/konsole" && -d "$D/sounds/otro" && -f "$HOME/.config/autostart/mio.desktop" ]] || { echo "quitó algo tuyo o no vacío"; exit 1; }
    rm -f "$BACKUP_DIR/.carpetas"; mkdir -p "$D/aurorae"; carpetas_vacias_quitar; [[ -d "$D/aurorae" ]] || { echo "sin lista, no se toca"; exit 1; }'
}

test_seguridad_systemd_sin_sesion() {  # sin systemd de usuario (SSH): los enlaces de «enable» se quitan igual
  in_minimo dev '
    u="$HOME/.config/systemd/user"; mkdir -p "$u/default.target.wants"; echo x > "$u/minimo-fondo.path"; echo x > "$u/minimo-fondo.service"
    ln -s "$u/minimo-fondo.path" "$u/default.target.wants/minimo-fondo.path"
    systemctl() { return 1; }; fondo_vigia false
    [[ ! -e "$u/minimo-fondo.path" && ! -L "$u/default.target.wants/minimo-fondo.path" ]] || { echo "quedó el enlace"; ls -la "$u" "$u/default.target.wants"; exit 1; }
    ln -s /nada "$u/default.target.wants/minimo-fondo.path"; fondo_vigia false     # enlace roto, sin unidades
    [[ ! -L "$u/default.target.wants/minimo-fondo.path" ]] || { echo "enlace roto"; exit 1; }'
}

test_seguridad_vigias_terminan() {  # sin Plasma, los vigilantes terminan enseguida y no escriben nada
  local h="$WORK/home-vigias" b="$WORK/bin-vigias" t0
  mkdir -p "$h/.config/minimo" "$h/.local/share/plasma/wallpapers/org.minimo.fondo" "$b"
  printf '#!/bin/sh\nexit 1\n' > "$b/qdbus6"; chmod +x "$b/qdbus6"
  printf '[Containments][1]\nlastScreen=0\nlocation=0\nplugin=org.kde.plasma.folder\nwallpaperplugin=org.kde.image\n' \
    > "$h/.config/plasma-org.kde.plasma.desktop-appletsrc"
  t0=$SECONDS
  env -i HOME="$h" PATH="$b:/usr/bin:/bin" timeout 10 sh "$ROOT/assets/scripts/fondo-vigia.sh" || { echo "fondo-vigia falló o se colgó"; return 1; }
  [[ $((SECONDS - t0)) -le 3 && ! -e "$h/.local/state/minimo/fondo-sincronizado" ]] || { echo "tardó o escribió estado"; return 1; }
  printf 'KWIN=6.4.5\n' > "$h/.config/minimo/efecto-bordes.conf"; t0=$SECONDS
  env -i HOME="$h" PATH="$b:/usr/bin:/bin" timeout 10 sh "$ROOT/assets/scripts/efecto-vigia.sh" || { echo "efecto-vigia"; return 1; }
  [[ $((SECONDS - t0)) -le 2 ]] || return 1
  ! grep -qE 'while true|sleep [0-9]{2,}' "$ROOT/assets/scripts/fondo-vigia.sh" "$ROOT/assets/scripts/efecto-vigia.sh" || { echo "bucle"; return 1; }
  grep -q '^Type=oneshot' <<<"$(in_minimo dev 'declare -f fondo_vigia' | tr -d "'" | sed 's/\\n/\n/g')" || { echo "el servicio no es oneshot"; return 1; }
}

test_seguridad_fondo_vigia_converge() {  # tras repartir el fondo, la siguiente escritura de Plasma no lo vuelve a llamar
  fv_setup || return
  fv_appletsrc "1 0 /img/nuevo.jpg" "2 0 /img/viejo.jpg"
  fv_run "[$(fv_desk 1 A 0 0 org.minimo.fondo /img/nuevo.jpg),$(fv_desk 2 B -1 0 org.minimo.fondo /img/viejo.jpg)]" A || return 1
  [[ -e "$WORK/fv-called" ]] || { echo "no repartió"; return 1; }
  rm -f "$WORK/fv-called"
  fv_appletsrc "1 0 /img/nuevo.jpg" "2 0 /img/nuevo.jpg"            # lo que Plasma guarda después del reparto
  fv_run "[]" A
  [[ ! -e "$WORK/fv-called" ]] || { echo "se volvió a llamar: bucle con Plasma"; return 1; }
}

# --- Íconos y carpetas --------------------------------------------------------------------
# packs ya «descargados» en la caché: install.sh falsos que anotan sus argumentos y crean las carpetas
fake_iconos_js='C="$ICONOS_CACHE"; IL="$OUT/iconos-$$.log"; : > "$IL"
    mkdir -p "$C/colloid/src/places/scalable" "$C/colloid/notint" "$C/tela/src/scalable/places-normal" \
             "$C/kora/kora/places/scalable" "$C/kora/kora/apps/scalable"
    printf "%s\n" "#!/bin/bash" "echo \"colloid \$*\" >> \"$IL\"" \
      "while [[ \$# -gt 0 ]]; do case \$1 in -d) d=\$2; shift ;; -n) n=\$2; shift ;; esac; shift; done" \
      "for v in Light Dark; do mkdir -p \"\$d/\$n-\$v/places/scalable\"; echo \"<svg><rect fill=\\\"#60c0f0\\\"/></svg>\" > \"\$d/\$n-\$v/places/scalable/folder.svg\"; done" \
      "mkdir -p \"\$d/\$n\"" > "$C/colloid/install.sh"
    printf "%s\n" "#!/bin/bash" "echo \"tela \$*\" >> \"$IL\"" \
      "while [[ \$# -gt 0 ]]; do case \$1 in -d) d=\$2; shift ;; -n) n=\$2; shift ;; *) c=\$1 ;; esac; shift; done" \
      "[[ \$c == standard ]] && c= || c=-\$c" \
      "for v in \"\" -light -dark; do mkdir -p \"\$d/\$n\$c\$v/scalable/places\"; done" > "$C/tela/install.sh"
    K="$C/kora/kora"; printf "[Icon Theme]\nName=Kora\nInherits=breeze,hicolor\n" > "$K/index.theme"; : > "$K/icon-theme.cache"
    echo "<svg><path style=\"fill:rgb(0,131,213)\"/><stop style=\"stop-color:rgb(18,197,255)\"/><path fill=\"#0b4f94\"/><path fill=\"#ffffff\"/></svg>" > "$K/places/scalable/folder.svg"
    echo "<svg><path fill=\"#0083d5\"/><path fill=\"#126c98\"/></svg>" > "$K/places/scalable/user-home.svg"
    echo "<svg><path fill=\"#e53935\"/></svg>" > "$K/places/scalable/folder-red.svg"
    echo "<svg><path fill=\"#0083d5\"/></svg>" > "$K/places/scalable/user-trash.svg"
    echo "<svg><path fill=\"#0083d5\"/></svg>" > "$K/apps/scalable/app.svg"
    ln -s folder.svg "$K/places/scalable/inode-directory.svg"
    for p in colloid tela kora; do touch "$C/$p/.minimo-ok"; done
    cp -a "$C/kora/kora" "$OUT/kora-original-$$"
    fetch() { echo "fetch $1" >> "$IL"; return 1; }'

test_iconos_state_cli_and_migration() {  # se guarda y se lee; las configuraciones viejas siguen valiendo
  in_minimo dev '
    S_ICONOS=kora S_CARPETAS=rojo; save_state; S_ICONOS=papirus S_CARPETAS=acento; load_state
    [[ $S_ICONOS == kora && $S_CARPETAS == rojo ]] || { echo "guardar: $S_ICONOS $S_CARPETAS"; exit 1; }
    grep -v "^ICONOS=" "$STATE" > "$OUT/st-$$"; mv "$OUT/st-$$" "$STATE"; S_ICONOS=colloid; load_state   # sin ICONOS: el de siempre
    [[ $S_ICONOS == colloid && $S_CARPETAS == rojo ]] || { echo "sin ICONOS: $S_ICONOS"; exit 1; }
    S_ICONOS=papirus; load_state; [[ $S_ICONOS == papirus ]] || exit 1
    sed -i "s/^CARPETAS=.*/CARPETAS=actual/" "$STATE"; S_CARPETAS=acento; load_state       # «dejar como están» de antes
    [[ $S_ICONOS == actual && $S_CARPETAS == acento ]] || { echo "migración: $S_ICONOS $S_CARPETAS"; exit 1; }
    save_state; grep -qx "ICONOS=actual" "$STATE" && grep -qx "CARPETAS=acento" "$STATE" || { cat "$STATE"; exit 1; }
    sed -i "s/^ICONOS=.*/ICONOS=nada/" "$STATE"; load_state; [[ $S_ICONOS == actual ]] || { echo "aceptó un valor raro"; exit 1; }' || return 1
  local o
  o=$(run_minimo dev --help); grep -q -- "--iconos papirus|colloid|tela|kora" <<<"$o" || { echo "falta en --help"; return 1; }
  o=$(run_minimo dev --iconos zz 2>&1); grep -q "Valor no válido: zz" <<<"$o" || { echo "$o"; return 1; }
  o=$(run_minimo dev --iconos kora --carpetas zz 2>&1); grep -q "Valor no válido: zz" <<<"$o" || { echo "--iconos no reconocido: $o"; return 1; }
  o=$(run_minimo dev --carpetas original --iconos tela --carpetas actual --modo zz 2>&1); grep -q "Valor no válido: zz" <<<"$o" \
    || { echo "--carpetas original/actual: $o"; return 1; }
}

test_iconos_folder_colors() {  # el color de las carpetas: acento (también Automático), de la lista u original
  in_minimo dev '
    S_ACENTO=verde S_MODO=oscuro S_CARPETAS=acento; resolve
    [[ "$(carpeta_hex)" == "${ACCHEX,,}" && -n "$ACCHEX" ]] || { echo "acento: $(carpeta_hex) $ACCHEX"; exit 1; }
    S_ACENTO=auto S_FONDO=azul; resolve; [[ "$(carpeta_hex)" == "#5294e2" ]] || { echo "auto azul: $(carpeta_hex)"; exit 1; }
    S_FONDO=pizarra; resolve; [[ "$(carpeta_hex)" == "#607d8b" ]] || { echo "auto pizarra: $(carpeta_hex)"; exit 1; }
    S_CARPETAS=rojo; [[ "$(carpeta_hex)" == "#e25252" ]] || exit 1
    S_CARPETAS=original; [[ -z "$(carpeta_hex)" ]] || exit 1
    S_ICONOS=tela S_CARPETAS=acento; [[ "$(tela_color)" == standard && "$(iconos_nombre)" == MinimoTela-dark ]] || { echo "tela acento: $(iconos_nombre)"; exit 1; }
    S_CARPETAS=rojo S_MODO=claro; [[ "$(iconos_nombre)" == MinimoTela-e25252-light ]] || { echo "tela rojo: $(iconos_nombre)"; exit 1; }
    S_CARPETAS=original; [[ "$(iconos_nombre)" == MinimoTela-5294e2-light ]] || { echo "tela original: $(iconos_nombre)"; exit 1; }
    S_ICONOS=colloid; [[ "$(iconos_nombre)" == MinimoColloid-Light ]] && S_MODO=oscuro && [[ "$(iconos_nombre)" == MinimoColloid-Dark ]] || exit 1
    S_ICONOS=kora; [[ "$(iconos_nombre)" == MinimoKora ]] || exit 1'
}

test_iconos_each_pack_installs() {  # cada pack con acento, un color y el original, en claro y oscuro
  in_minimo dev "$fake_iconos_js"'
    kw() { echo "kw $*" >> "$IL"; }
    for m in oscuro claro; do
      S_MODO=$m S_ACENTO=rojo; resolve
      S_ICONOS=colloid S_CARPETAS=acento; : > "$IL"; apply_iconos >/dev/null
      grep -qx "colloid -d $D/icons -n MinimoColloid" "$IL" || { echo "colloid acento:"; cat "$IL"; exit 1; }
      [[ $ICON_THEME == MinimoColloid-$([[ $m == claro ]] && echo Light || echo Dark) ]] || { echo "variante: $ICON_THEME"; exit 1; }
      grep -q "#60c0f0" "$D/icons/MinimoColloid-Dark/places/scalable/folder.svg" || { echo "acento: tocó el color que sigue al esquema"; exit 1; }
      S_CARPETAS=verde; : > "$IL"; apply_iconos >/dev/null
      grep -qx "colloid -d $D/icons -n MinimoColloid --notint" "$IL" || { echo "colloid fijo:"; cat "$IL"; exit 1; }
      grep -q "#87b158" "$D/icons/MinimoColloid-Light/places/scalable/folder.svg" && ! grep -q "#60c0f0" "$D/icons/MinimoColloid-Dark/places/scalable/folder.svg" \
        || { echo "colloid verde"; exit 1; }
      S_CARPETAS=original; apply_iconos >/dev/null; grep -q "#60c0f0" "$D/icons/MinimoColloid-Light/places/scalable/folder.svg" || { echo "colloid original"; exit 1; }
      S_ICONOS=tela S_CARPETAS=acento; : > "$IL"; apply_iconos >/dev/null
      grep -qx "tela -d $D/icons -n MinimoTela standard" "$IL" && [[ $ICON_THEME == MinimoTela-$([[ $m == claro ]] && echo light || echo dark) ]] \
        || { echo "tela acento: $ICON_THEME"; cat "$IL"; exit 1; }
      [[ -z "$(ls -d "$D/icons/"MinimoColloid* 2>/dev/null)" ]] || { echo "quedó Colloid al cambiar de pack"; exit 1; }
      S_CARPETAS=cian; : > "$IL"; apply_iconos >/dev/null; grep -qx "tela -d $D/icons -n MinimoTela 00acc1" "$IL" || { cat "$IL"; exit 1; }
      S_CARPETAS=original; : > "$IL"; apply_iconos >/dev/null; grep -qx "tela -d $D/icons -n MinimoTela 5294e2" "$IL" || { cat "$IL"; exit 1; }
      S_ICONOS=kora S_CARPETAS=acento; apply_iconos >/dev/null
      [[ $ICON_THEME == MinimoKora ]] && grep -qx "Name=Minimo Kora" "$D/icons/MinimoKora/index.theme" || { echo "kora: $ICON_THEME"; exit 1; }
      ! grep -q "rgb(0,131,213)" "$D/icons/MinimoKora/places/scalable/folder.svg" || { echo "kora acento sin color"; exit 1; }
      kc="$D/icons/MinimoKora/icon-theme.cache"   # la del pack se quita; gtk-update-icon-cache hace una nueva si está
      [[ ! -e "$kc" || -s "$kc" ]] || { echo "quedó la caché vieja de Kora"; exit 1; }
    done
    : > "$IL"; apply_iconos >/dev/null; [[ ! -s "$IL" ]] || { echo "reinstaló sin cambios"; exit 1; }   # nada cambió: nada que hacer
    [[ ! -s "$OUT/fetch-$$.log" ]] && ! grep -q "^fetch" "$IL" || { echo "descargó con la caché llena"; exit 1; }'
}

test_iconos_kora_recolor_only_folders() {  # solo las carpetas, con sus sombras; siempre desde la copia original
  command -v python3 >/dev/null || { echo "sin python3"; return 77; }
  in_minimo dev "$fake_iconos_js"'
    K="$D/icons/MinimoKora/places/scalable"; O="$OUT/kora-original-$$/places/scalable"
    S_ICONOS=kora S_MODO=oscuro S_CARPETAS=rojo; resolve; apply_iconos >/dev/null; cp "$K/folder.svg" "$OUT/rojo-$$.svg"
    f=$(cat "$K/folder.svg"); h=$(cat "$K/user-home.svg")
    ! grep -qi "rgb(0,131,213)\|rgb(18,197,255)\|#0b4f94" <<<"$f" && grep -q "#ffffff" <<<"$f" || { echo "carpeta: $f"; exit 1; }
    ! grep -qi "#0083d5\|#126c98" <<<"$h" || { echo "user-home sin cambiar"; exit 1; }
    cmp -s "$K/folder-red.svg" "$O/folder-red.svg" && cmp -s "$K/user-trash.svg" "$O/user-trash.svg" \
      && cmp -s "$D/icons/MinimoKora/apps/scalable/app.svg" "$OUT/kora-original-$$/apps/scalable/app.svg" || { echo "tocó otros íconos"; exit 1; }
    [[ -L "$K/inode-directory.svg" && "$(readlink "$K/inode-directory.svg")" == folder.svg ]] || { echo "rompió el enlace"; exit 1; }
    # rojo: tonos rojizos que conservan luces y sombras (el más oscuro sigue siendo el más oscuro)
    python3 -I - "$K/folder.svg" <<"PY" || exit 1
import colorsys, re, sys
t = open(sys.argv[1]).read()
cs = [c for c in re.findall(r"#[0-9a-f]{6}", t) if c != "#ffffff"]
hl = [colorsys.rgb_to_hls(*(int(c[i:i+2], 16) / 255 for i in (1, 3, 5))) for c in cs]
assert len(hl) == 3, cs
assert all(h < 0.08 or h > 0.92 for h, l, s in hl), cs
assert hl[2][1] < min(hl[0][1], hl[1][1]), cs
PY
    S_CARPETAS=azul; apply_iconos >/dev/null; S_CARPETAS=rojo; apply_iconos >/dev/null
    cmp -s "$K/folder.svg" "$OUT/rojo-$$.svg" || { echo "no es reproducible desde el original"; exit 1; }
    S_CARPETAS=original; apply_iconos >/dev/null
    diff -r "$D/icons/MinimoKora" "$OUT/kora-original-$$" | grep -v "icon-theme.cache\|index.theme" | grep . && { echo "original distinto"; exit 1; }
    S_ACENTO=verde S_CARPETAS=acento; resolve; apply_iconos >/dev/null; v=$(cat "$K/folder.svg")
    S_ACENTO=rojo; resolve; apply_iconos >/dev/null                         # cambiar el acento vuelve a pintarlas
    [[ "$(cat "$K/folder.svg")" != "$v" ]] || { echo "no siguió al acento"; exit 1; }'
}

test_iconos_download_failure_falls_back() {  # sin red: aviso, Papirus y sigue
  in_minimo dev '
    fetch() { return 1; }
    S_ICONOS=colloid; resolve; iconos_preparar > "$OUT/ic-$$" 2>&1
    [[ $S_ICONOS == papirus ]] && grep -q "No se pudieron descargar los íconos Colloid; se usará Papirus" "$OUT/ic-$$" || { cat "$OUT/ic-$$"; exit 1; }
    [[ -z "$(ls -A "$ICONOS_CACHE" 2>/dev/null)" ]] || { echo "quedó basura en la caché"; ls -A "$ICONOS_CACHE"; exit 1; }
    MINIMO_LANG=en UI=en; S_ICONOS=kora; iconos_preparar > "$OUT/ic-$$" 2>&1
    grep -q "Could not download the icons Kora; Papirus will be used" "$OUT/ic-$$" || { cat "$OUT/ic-$$"; exit 1; }'
}

test_iconos_restore_removes_packs() {  # «Volver a como estaba» quita los packs y su caché
  in_minimo dev "$fake_iconos_js"'
    S_ICONOS=tela S_CARPETAS=rojo; resolve; apply_iconos >/dev/null
    [[ -n "$(iconos_archivos)" ]] && grep -qx "icons/MinimoTela-e25252-dark" <<<"$(iconos_archivos)" || { iconos_archivos; exit 1; }
    remove_minimo_files >/dev/null 2>&1
    [[ -z "$(ls -d "$D/icons/"Minimo* 2>/dev/null)" && ! -e "$ICONOS_CACHE" ]] || { echo "quedaron"; ls "$D/icons"; exit 1; }
    grep -q "iconos_archivos" <<<"$(declare -f do_factory)" && grep -q "ICONOS_CACHE" <<<"$(declare -f do_factory)" \
      || { echo "restablecer de fábrica no los conoce"; exit 1; }'
}

test_iconos_papirus_paths() {  # Papirus: original = papirus-folders -D; con otro pack no se baja Papirus
  in_minimo dev "$fake_iconos_js"'
    run_pf() { echo "pf $*" >> "$IL"; }; mkdir -p "$D/icons/Papirus-Dark" "$D/icons/Papirus" "$BACKUP_DIR" "$HOME/.local/bin"
    touch "$BACKUP_DIR/.descargado"; printf "#!/bin/sh\n" > "$HOME/.local/bin/papirus-folders"; chmod +x "$HOME/.local/bin/papirus-folders"
    S_ICONOS=papirus S_CARPETAS=original; resolve; : > "$IL"; apply_folders >/dev/null
    grep -qx "pf -D --theme Papirus-Dark" "$IL" && grep -qx "pf -D --theme Papirus" "$IL" || { cat "$IL"; exit 1; }
    S_CARPETAS=rojo; resolve; : > "$IL"; apply_folders >/dev/null; grep -qx "pf -C red --theme Papirus" "$IL" || { cat "$IL"; exit 1; }
    S_ICONOS=kora; resolve; apply_folders >/dev/null; S_ICONOS=papirus; apply_folders >/dev/null   # de Kora a Papirus
    [[ ! -e "$D/icons/MinimoKora" ]] || { echo "quedó Kora al volver a Papirus"; exit 1; }
    rm -rf "$D/icons/Papirus-Dark" "$D/icons/Papirus"; S_FUENTE=actual S_FUENTE_TERM=actual S_ICONOS=kora; : > "$IL"
    apply_downloads >/dev/null 2>&1; ! grep -qi "papirus" "$IL" || { echo "bajó Papirus sin usarlo"; cat "$IL"; exit 1; }
    S_ICONOS=actual; : > "$IL"; apply_folders >/dev/null; [[ ! -s "$IL" ]] || { echo "tocó los íconos con «mantener»"; exit 1; }'
}

test_iconos_wizard_step_and_summary() {  # pack y después color; «Mantener mis íconos» no pregunta más
  in_minimo dev '
    header() { :; }; ALLOW_BACK=1
    paso() { printf "%s\n" "$@" > "$OUT/in-$$"; step_carpetas "" < "$OUT/in-$$" > "$OUT/paso-$$" 2>&1; }
    paso 3 2 2; [[ $S_ICONOS == tela && $S_CARPETAS == rojo ]] || { echo "tela rojo: $S_ICONOS $S_CARPETAS"; cat "$OUT/paso-$$"; exit 1; }
    grep -q "Las carpetas de Tela Circle" "$OUT/paso-$$" || { echo "sin subtítulo"; exit 1; }
    paso 2 1; [[ $S_ICONOS == colloid && $S_CARPETAS == acento ]] || exit 1
    paso 4 3; [[ $S_ICONOS == kora && $S_CARPETAS == original ]] || exit 1
    paso 5; [[ $S_ICONOS == actual ]] || exit 1
    paso 1 0 0; [[ $S_ICONOS == papirus ]] || { echo "volver: $S_ICONOS"; exit 1; }   # volver desde el color: a la lista de packs
    paso 1 2 0 0 0; [[ $S_CARPETAS == original ]] || { echo "volver desde la lista de colores: $S_CARPETAS"; exit 1; }
    S_ICONOS=colloid S_CARPETAS=acento; o=$(summary_lines 1 | sed "s/\x1b\[[0-9;]*m//g")
    grep -E "^ +4  Íconos y carpetas \.+ +Colloid · carpetas del acento$" <<<"$o" >/dev/null || { echo "$o"; exit 1; }
    S_ICONOS=papirus S_CARPETAS=azul; grep -q "Papirus · carpetas: Azul" <<<"$(summary_lines 1)" || exit 1
    S_ICONOS=kora S_CARPETAS=original; grep -q "Kora · carpetas originales" <<<"$(summary_lines 1)" || exit 1
    MINIMO_LANG=en UI=en; S_ICONOS=tela S_CARPETAS=acento; grep -q "Icons and folders .* Tela Circle · accent folders" <<<"$(summary_lines 1)" \
      || { summary_lines 1; exit 1; }'
}

# --- Ejecutar ------------------------------------------------------------------------
echo "Minimo · pruebas"
while read -r fn; do t "${fn#test_}" "$fn"; done < <(declare -F | awk '{print $3}' | grep '^test_')
echo
printf '%d correctas, %d fallidas, %d omitidas\n' "$PASS" "$FAIL" "$SKIP"
[[ $FAIL -eq 0 ]] || { printf '  falló: %s\n' "${FAILED[@]}"; exit 1; }
