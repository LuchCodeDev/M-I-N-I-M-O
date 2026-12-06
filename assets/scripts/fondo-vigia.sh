#!/bin/sh
# Minimo — si cambias el fondo con «Imagen» o con «Establecer como fondo» (Dolphin, Gwenview…),
# lo pasa a Minimo con esa misma imagen: el reloj y los widgets no desaparecen.
# También da el mismo fondo a cada entorno de escritorio nuevo. No queda nada corriendo:
# systemd lo despierta solo cuando Plasma guarda la configuración del escritorio.
cfg="${XDG_CONFIG_HOME:-$HOME/.config}/plasma-org.kde.plasma.desktop-appletsrc"
[ -r "$cfg" ] || exit 0
[ -d "${XDG_DATA_HOME:-$HOME/.local/share}/plasma/wallpapers/org.minimo.fondo" ] || exit 0

# ¿hay algún escritorio con el tipo de fondo «Imagen»? (comprobación rápida, sin tocar Plasma)
awk '
  function check() { if (wp == "org.kde.image" && plugin != "org.kde.panel" && plugin !~ /systemtray/ && (loc == "" || loc == "0")) found = 1 }
  /^\[/ { if (top) check(); top = ($0 ~ /^\[Containments\]\[[0-9]+\]$/); plugin = ""; wp = ""; loc = ""; next }
  top && /^plugin=/          { plugin = substr($0, 8) }
  top && /^wallpaperplugin=/ { wp = substr($0, 17) }
  top && /^location=/        { loc = substr($0, 10) }
  END { if (top) check(); exit found ? 0 : 1 }
' "$cfg" || exit 0

q=""
for c in qdbus6 qdbus-qt6 qdbus; do
  if command -v "$c" >/dev/null 2>&1; then q=$c; break; fi
done
[ -n "$q" ] || exit 0
sleep 1   # deja que Plasma termine de aplicar el cambio

"$q" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$(cat <<'JS'
var M = ["Wallpaper", "org.minimo.fondo", "General"];
var KEYS = ["Clock", "Cpu", "Ram", "Gpu", "Disk", "Procs", "Uptime", "Order", "Side", "MinimoImage"];
var ps = -1;
panels().forEach(function (p) {
  if (ps < 0 && p.widgets("org.kde.plasma.icontasks").length > 0) ps = p.screen;
});
var all = desktops();
function own(d) { d.currentConfigGroup = M; return String(d.readConfig("Image", "") || ""); }
function imageOf(d) { d.currentConfigGroup = ["Wallpaper", "org.kde.image", "General"]; return String(d.readConfig("Image", "") || ""); }
function toMinimo(d, img) {
  d.wallpaperPlugin = "org.minimo.fondo";
  d.currentConfigGroup = M;
  if (img != "") { d.writeConfig("Image", img); d.writeConfig("UserImage", img); }
}
// 1) escritorios que ya usaban Minimo: la imagen nueva se queda, con su reloj y sus widgets
all.forEach(function (d) {
  if (d.wallpaperPlugin == "org.kde.image" && own(d) != "") toMinimo(d, imageOf(d));
});
// 2) escritorios nuevos (p. ej. un entorno recién abierto): igual que los demás
var ref = null;
all.forEach(function (d) {
  if (d.wallpaperPlugin == "org.minimo.fondo" && (ref === null || d.screen == ps)) ref = d;
});
if (ref !== null) all.forEach(function (d) {
  if (d.wallpaperPlugin != "org.kde.image") return;
  var img = imageOf(d);
  ref.currentConfigGroup = M;
  var copy = {};
  KEYS.forEach(function (k) { copy[k] = ref.readConfig(k, ""); });
  var widgets = ps >= 0 ? (d.screen == ps) : ref.readConfig("Widgets", false);
  if (img == "" || img.indexOf("/wallpapers/Next") >= 0) img = String(ref.readConfig("Image", "") || "");
  toMinimo(d, img);
  for (var k in copy) { if (copy[k] !== "") d.writeConfig(k, copy[k]); }
  d.writeConfig("Widgets", widgets);
});
JS
)" >/dev/null 2>&1 || true
exit 0
