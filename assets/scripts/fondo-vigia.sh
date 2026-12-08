#!/bin/sh
# Minimo — si cambias el fondo con «Imagen» o con «Establecer como fondo» (Dolphin, Gwenview…),
# lo pasa a Minimo con esa misma imagen: el reloj y los widgets no desaparecen.
# Si cambias el fondo en un entorno, los demás entornos toman esa misma imagen
# (pantalla por pantalla: cada monitor conserva su propio fondo).
# También da el mismo fondo a cada entorno de escritorio nuevo. No queda nada corriendo:
# systemd lo despierta solo cuando Plasma guarda la configuración del escritorio.
cfg="${XDG_CONFIG_HOME:-$HOME/.config}/plasma-org.kde.plasma.desktop-appletsrc"
st="${XDG_STATE_HOME:-$HOME/.local/state}/minimo/fondo-sincronizado"
tab=$(printf '\t')
[ -r "$cfg" ] || exit 0
[ -d "${XDG_DATA_HOME:-$HOME/.local/share}/plasma/wallpapers/org.minimo.fondo" ] || exit 0

# ¿hay algo que hacer? (comprobación rápida, sin tocar Plasma)
#  - algún escritorio con el tipo de fondo «Imagen», o
#  - dos escritorios Minimo de la misma pantalla (p. ej. dos entornos) con imágenes distintas
awk '
  /^\[/ {
    id = ""
    if (match($0, /^\[Containments\]\[[0-9]+\]/)) id = substr($0, 16, RLENGTH - 16)
    grp = $0; next
  }
  id == "" { next }
  grp == "[Containments][" id "]" {
    if (/^plugin=/)          plugin[id] = substr($0, 8)
    if (/^wallpaperplugin=/) wp[id]     = substr($0, 17)
    if (/^location=/)        loc[id]    = substr($0, 10)
    if (/^lastScreen=/)      scr[id]    = substr($0, 12)
    next
  }
  grp == "[Containments][" id "][Wallpaper][org.minimo.fondo][General]" && /^Image=/ { img[id] = substr($0, 7) }
  END {
    for (c in wp) {
      if (plugin[c] == "org.kde.panel" || plugin[c] ~ /systemtray/) continue
      if (!(loc[c] == "" || loc[c] == "0")) continue
      if (wp[c] == "org.kde.image") found = 1
      if (wp[c] == "org.minimo.fondo") {
        s = scr[c]
        if ((s in seen) && seen[s] != img[c]) found = 1
        seen[s] = img[c]
      }
    }
    exit found ? 0 : 1
  }
' "$cfg" || exit 0

q=""
for c in qdbus6 qdbus-qt6 qdbus; do
  if command -v "$c" >/dev/null 2>&1; then q=$c; break; fi
done
[ -n "$q" ] || exit 0
sleep 1   # deja que Plasma termine de aplicar el cambio

# el último fondo que se repartió, por pantalla («pantalla<TAB>imagen» por línea) → objeto JS
last="var LAST = {"
if [ -r "$st" ]; then
  while IFS="$tab" read -r s img; do
    case "$s" in ''|*[!0-9-]*) continue ;; esac
    img=$(printf '%s' "$img" | sed 's/\\/\\\\/g; s/"/\\"/g')
    last="$last\"$s\": \"$img\", "
  done < "$st"
fi
last="$last};"

out=$("$q" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$last
$(cat <<'JS'
var M = ["Wallpaper", "org.minimo.fondo", "General"];
var KEYS = ["Clock", "Cpu", "Ram", "Gpu", "Disk", "Procs", "Uptime", "Order", "Side", "MinimoImage"];
var ps = -1;
panels().forEach(function (p) {
  if (ps < 0 && p.widgets("org.kde.plasma.icontasks").length > 0) ps = p.screen;
});
var all = desktops();
var cur = String(currentActivity() || "");
function own(d) { d.currentConfigGroup = M; return String(d.readConfig("Image", "") || ""); }
function imageOf(d) { d.currentConfigGroup = ["Wallpaper", "org.kde.image", "General"]; return String(d.readConfig("Image", "") || ""); }
function top(d, k, def) { d.currentConfigGroup = []; return d.readConfig(k, def); }
// pantalla del escritorio: los de otros entornos no están a la vista, así que se usa la última conocida
function scr(d) {
  var s = d.screen;
  if (s === undefined || s === null || s < 0) s = parseInt(top(d, "lastScreen", -1), 10);
  return String(isNaN(s) ? -1 : s);
}
function act(d) { return String(top(d, "activityId", "") || ""); }
function setImage(d, img) {
  d.currentConfigGroup = M;
  d.writeConfig("Image", img);
  d.writeConfig("UserImage", img);
}
function toMinimo(d, img) {
  d.wallpaperPlugin = "org.minimo.fondo";
  if (img != "") setImage(d, img);
  d.currentConfigGroup = M;
}
// 1) escritorios que ya usaban Minimo: la imagen nueva se queda, con su reloj y sus widgets
all.forEach(function (d) {
  if (d.wallpaperPlugin == "org.kde.image" && own(d) != "") toMinimo(d, imageOf(d));
});
// 2) escritorios nuevos (p. ej. un entorno recién abierto): igual que los demás
var ref = null;
all.forEach(function (d) {
  if (d.wallpaperPlugin == "org.minimo.fondo" && (ref === null || scr(d) == String(ps))) ref = d;
});
if (ref !== null) all.forEach(function (d) {
  if (d.wallpaperPlugin != "org.kde.image") return;
  var img = imageOf(d);
  ref.currentConfigGroup = M;
  var copy = {};
  KEYS.forEach(function (k) { copy[k] = ref.readConfig(k, ""); });
  var widgets = ps >= 0 ? (scr(d) == String(ps)) : ref.readConfig("Widgets", false);
  if (img == "" || img.indexOf("/wallpapers/Next") >= 0) {
    var s = scr(d);
    ref.currentConfigGroup = M;
    img = LAST.hasOwnProperty(s) ? LAST[s] : String(ref.readConfig("Image", "") || "");
  }
  toMinimo(d, img);
  for (var k in copy) { if (copy[k] !== "") d.writeConfig(k, copy[k]); }
  d.writeConfig("Widgets", widgets);
});
// 3) el mismo fondo en todos los entornos: en cada pantalla manda el escritorio cuyo fondo
//    cambió desde la última vez (si hay varios, el del entorno en el que estás)
var byScreen = {};
all.forEach(function (d) {
  if (d.wallpaperPlugin != "org.minimo.fondo") return;
  var s = scr(d);
  if (!byScreen.hasOwnProperty(s)) byScreen[s] = [];
  byScreen[s].push(d);
});
var out = "";
for (var s in byScreen) {
  var ds = byScreen[s], last = LAST.hasOwnProperty(s) ? LAST[s] : null, pick = null;
  ds.forEach(function (d) {
    if (own(d) == "" || (last !== null && own(d) == last)) return;
    if (pick === null || act(d) == cur) pick = d;
  });
  var img = pick !== null ? own(pick) : last;
  if (img === null || img == "") continue;
  ds.forEach(function (d) { if (own(d) != img) setImage(d, img); });
  out += s + "\t" + img + "\n";
}
print(out);
JS
)" 2>/dev/null) || exit 0

# guarda lo repartido para saber, la próxima vez, qué fondo es el nuevo
if [ -n "$out" ]; then
  mkdir -p "$(dirname "$st")"
  if printf '%s\n' "$out" | grep -E "^-?[0-9]+$tab" > "$st.tmp"; then mv -f "$st.tmp" "$st"; else rm -f "$st.tmp"; fi
fi
exit 0
