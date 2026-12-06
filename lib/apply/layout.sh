#@ lib/apply/layout.sh — KRunner, menú, fondo, reloj y barras (scripts de Plasma)
apply_krunner() {
  say "Buscador · $(name_of BUSCADORES "$S_BUSCADOR")"
  local p
  if [[ "$S_BUSCADOR" == minimal ]]; then
    kw krunnerrc General FreeFloating true            # centrado en la pantalla
    kw krunnerrc General RetainPriorSearch false      # se abre limpio
    for p in krunner_webshortcuts krunner_dictionary krunner_spellcheck krunner_konsoleprofiles; do
      kw krunnerrc Plugins "${p}Enabled" false
    done
  else
    kdel krunnerrc General FreeFloating
    kdel krunnerrc General RetainPriorSearch
    for p in krunner_webshortcuts krunner_dictionary krunner_spellcheck krunner_konsoleprofiles; do
      kdel krunnerrc Plugins "${p}Enabled"
    done
  fi
  return 0
}

kickoff_js() {  # configura el lanzador k: ícono y diseño del menú de inicio
  local compact=false favs=0 apps=1 names=2 actions=0 sysfav='"suspend","hibernate","reboot","shutdown"' caps=true hover=false newapps=true
  if [[ "$S_MENU" == minimal ]]; then
    compact=true; favs=1; apps=1; names=0; actions=2; sysfav='"suspend","reboot","shutdown"'; caps=false; hover=true; newapps=false
  fi
  cat <<JSEOF
  k.currentConfigGroup = ["General"];
  k.writeConfig("icon", "$LAUNCHER_ICON");
  k.writeConfig("compactMode", $compact);
  k.writeConfig("favoritesDisplay", $favs);
  k.writeConfig("applicationsDisplay", $apps);
  k.writeConfig("appNameFormat", $names);
  k.writeConfig("primaryActions", $actions);
  k.writeConfig("systemFavorites", [$sysfav]);
  k.writeConfig("showActionButtonCaptions", $caps);
  k.writeConfig("switchCategoryOnHover", $hover);
  k.writeConfig("highlightNewlyInstalledApps", $newapps);
JSEOF
}

wallpaper_js() {  # fondo Minimo en todas las pantallas; reloj y monitor solo en la de la barra
  local clock=false wcpu=false wram=false wgpu=false wdisk=false wproc=false wup=false side=left
  has_w reloj && clock=true
  has_w cpu && wcpu=true
  has_w ram && wram=true
  has_w gpu && wgpu=true
  has_w disco && wdisk=true
  has_w procesos && wproc=true
  has_w encendido && wup=true
  [[ "$S_LADO" == derecha ]] && side=right
  local keep=false force=false fallback="" mine=""
  [[ "${FONDO_ELEGIDO:-0}" -eq 1 ]] && force=true     # elegiste el fondo en este momento
  if [[ "$S_FONDO" == actual ]]; then
    keep=true
    [[ -d /usr/share/wallpapers/Next ]] && fallback="file:///usr/share/wallpapers/Next/"
  fi
  [[ -n "$WALL" ]] && mine="file://$WALL"
  cat <<JSEOF
var ps = -1;
panels().forEach(function (p) {
  if (ps < 0 && p.widgets("org.kde.plasma.icontasks").length > 0) ps = p.screen;
});
if (ps < 0) ps = 0;
desktops().forEach(function (d) {
  d.widgets().forEach(function (w) {
    if (w.type == "org.minimo.clock" || w.type == "org.minimo.monitor") w.remove();
  });
  var img = "$mine";
  d.currentConfigGroup = ["Wallpaper", "org.minimo.fondo", "General"];
  var own = String(d.readConfig("Image", "") || "");
  if (!$keep && !$force && own != "" && own.indexOf("/wallpapers/Minimo/") < 0) img = own;   // tu imagen se respeta
  if ($keep) {                                 // mantener el fondo que ya tenías
    var cur = (own != "" && own.indexOf("/wallpapers/Minimo/") < 0) ? own : "";
    d.currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
    if (!cur) cur = String(d.readConfig("Image", "") || "");
    if (!cur || cur.indexOf("/wallpapers/Minimo/") >= 0) {
      d.currentConfigGroup = ["Wallpaper", "org.minimo.fondo", "General"];
      cur = String(d.readConfig("UserImage", "") || "");
    }
    img = cur || "$fallback";
  }
  d.wallpaperPlugin = "org.minimo.fondo";
  d.currentConfigGroup = ["Wallpaper", "org.minimo.fondo", "General"];
  if (img != "$mine") d.writeConfig("UserImage", img);
  d.writeConfig("MinimoImage", "$mine");
  d.writeConfig("Image", img);
  d.writeConfig("Widgets", d.screen == ps);
  d.writeConfig("Clock", $clock);
  d.writeConfig("Cpu", $wcpu);
  d.writeConfig("Ram", $wram);
  d.writeConfig("Gpu", $wgpu);
  d.writeConfig("Disk", $wdisk);
  d.writeConfig("Procs", $wproc);
  d.writeConfig("Uptime", $wup);
  d.writeConfig("Order", "$S_ORDEN");
  d.writeConfig("Side", "$side");
});
JSEOF
}

clock_js() {  # reloj de la barra: fecha corta y hora de 24 h
  cat <<JSEOF
c.currentConfigGroup = ["Appearance"];
c.writeConfig("showDate", $1);
c.writeConfig("dateDisplayFormat", 1);
c.writeConfig("dateFormat", "custom");
c.writeConfig("customDateFormat", "ddd d MMM");
c.writeConfig("use24hFormat", 2);
c.writeConfig("showSeconds", 0);
JSEOF
}

entornos_js() {  # $1 = barra, $2 = true si solo se muestran los abiertos (siempre false: deben verse)
  [[ "$S_ENTORNOS" == si ]] || return 0
  cat <<JSEOF
var en = $1.addWidget("org.minimo.entornos");
en.currentConfigGroup = ["General"];
en.writeConfig("onlyOpen", $2);
JSEOF
}

panels_js() {  # crea las barras: translúcidas, flotantes y redondeadas
  cat <<JSEOF
panels().forEach(function (p) { p.remove(); });
JSEOF
  if [[ "$S_BARRA" == dos ]]; then
    cat <<JSEOF
var top = new Panel;
top.location = "top";
top.height = 28;
try { top.floating = true; } catch (e) {}
try { top.lengthMode = "fill"; } catch (e) {}
top.hiding = "none";
var k = top.addWidget("org.kde.plasma.kickoff");
$(kickoff_js)
$(entornos_js top false)
top.addWidget("org.kde.plasma.panelspacer");
var c = top.addWidget("org.kde.plasma.digitalclock");
$(clock_js true)
top.addWidget("org.kde.plasma.panelspacer");
top.addWidget("org.kde.plasma.systemtray");
print("MINIMO_PANEL " + top.id);
var dock = new Panel;
dock.location = "bottom";
dock.height = 48;
try { dock.floating = true; } catch (e) {}
try { dock.lengthMode = "fit"; } catch (e) {}
try { dock.alignment = "center"; } catch (e) {}
dock.hiding = "dodgewindows";
var t = dock.addWidget("org.kde.plasma.icontasks");
t.currentConfigGroup = ["General"];
t.writeConfig("launchers", ["preferred://browser", "applications:org.kde.dolphin.desktop", "applications:org.kde.konsole.desktop", "applications:systemsettings.desktop"]);
t.writeConfig("indicateAudioStreams", false);
t.writeConfig("iconSpacing", 1);
print("MINIMO_PANEL " + dock.id);
JSEOF
  else
    cat <<JSEOF
var p = new Panel;
p.location = "bottom";
p.height = 40;
try { p.floating = true; } catch (e) {}
try { p.lengthMode = "fit"; } catch (e) {}
try { p.alignment = "center"; } catch (e) {}
p.hiding = "dodgewindows";
var k = p.addWidget("org.kde.plasma.kickoff");
$(kickoff_js)
var t = p.addWidget("org.kde.plasma.icontasks");
t.currentConfigGroup = ["General"];
t.writeConfig("launchers", "");
t.writeConfig("indicateAudioStreams", false);
t.writeConfig("iconSpacing", 0);
$(entornos_js p false)
p.addWidget("org.kde.plasma.marginsseparator");
p.addWidget("org.kde.plasma.systemtray");
var c = p.addWidget("org.kde.plasma.digitalclock");
$(clock_js false)
print("MINIMO_PANEL " + p.id);
JSEOF
  fi
}

translucent_panels() {  # barras translúcidas (con desenfoque) para un aspecto ligero
  local id
  while read -r _ id; do
    [[ "$id" =~ ^[0-9]+$ ]] || continue
    kwriteconfig6 --file plasmashellrc --group PlasmaViews --group "Panel $id" --key panelOpacity 2
  done < <(grep '^MINIMO_PANEL ' <<<"$PLASMA_OUT" || true)
  return 0
}

am() { "$QDBUS" org.kde.ActivityManager /ActivityManager/Activities "org.kde.ActivityManager.Activities.$1" "${@:2}" 2>/dev/null || true; }

