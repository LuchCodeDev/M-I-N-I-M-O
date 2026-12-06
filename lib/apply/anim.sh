#@ lib/apply/anim.sh — Efectos y animaciones de KWin
MINIMO_FX=(minimo_ventanas minimo_minimizar minimo_menus)
KDE_FX=(scale glide fade squash magiclamp fadingpopups sheet wobblywindows slide fadedesktop maximize login logout)

install_effects() {  # efectos de animación propios de Minimo (KWin, JavaScript)
  local id
  for id in ventanas minimizar menus; do
    rm -rf -- "$D/kwin/effects/minimo_$id"
    write_file "$D/kwin/effects/minimo_$id/metadata.json"       "fx.meta-$id.json"
    write_file "$D/kwin/effects/minimo_$id/contents/code/main.js" "fx.$id.js"
  done
  return 0
}

apply_anim() {
  local row speed e
  row=$(row_of ANIMS "$S_ANIM"); speed=$(field "$row" 3)
  say "Animaciones · $(field "$row" 2)"
  kw kdeglobals KDE AnimationDurationFactor "$speed"
  on()  { for e in "$@"; do kw kwinrc Plugins "${e}Enabled" true;  done; }
  off() { for e in "$@"; do kw kwinrc Plugins "${e}Enabled" false; done; }
  for e in InScale OutScale InOpacity OutOpacity; do kdel kwinrc Effect-scale "$e"; done   # restos de versiones anteriores
  case "$S_ANIM" in
    minimo|minimo_agil)
      off scale glide fade squash magiclamp fadingpopups sheet wobblywindows slide
      on "${MINIMO_FX[@]}" fadedesktop maximize login logout blur ;;
    kde)
      off "${MINIMO_FX[@]}"
      for e in "${KDE_FX[@]}"; do kdel kwinrc Plugins "${e}Enabled"; done                 # vuelven los valores de fábrica
      on blur ;;
    ninguna)
      off "${MINIMO_FX[@]}" "${KDE_FX[@]}" ;;
  esac
  # aplica al momento, sin cerrar sesión
  "$QDBUS" org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true
  for e in "${MINIMO_FX[@]}"; do
    if [[ "$S_ANIM" == minimo* ]]; then
      "$QDBUS" org.kde.KWin /Effects org.kde.kwin.Effects.loadEffect "$e" >/dev/null 2>&1 || true
    else
      "$QDBUS" org.kde.KWin /Effects org.kde.kwin.Effects.unloadEffect "$e" >/dev/null 2>&1 || true
    fi
  done
  if [[ "$S_ANIM" == minimo* ]]; then
    for e in scale glide fade squash magiclamp fadingpopups sheet; do
      "$QDBUS" org.kde.KWin /Effects org.kde.kwin.Effects.unloadEffect "$e" >/dev/null 2>&1 || true
    done
  fi
  return 0
}

