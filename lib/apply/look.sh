#@ lib/apply/look.sh — Colores, fuente, decoración y pantalla de bloqueo
ini_get() {  # archivo grupo clave → valor en un archivo .ini (vacío si no está)
  [[ -f "$1" ]] || return 0
  awk -v g="[$2]" -v k="$3" '
    /^\[/ { in_g = ($0 == g); next }
    in_g && index($0, k "=") == 1 { print substr($0, length(k) + 2); exit }' "$1"
}
restore_desktop_fonts() {  # «Mantener la actual»: si Minimo puso Jost, vuelven tus tipografías de antes
  local g k v
  for g in General:font General:menuFont General:toolBarFont General:smallestReadableFont WM:activeFont; do
    k=${g#*:}; g=${g%%:*}
    [[ "$(kr kdeglobals "$g" "$k")" == Jost,* ]] || continue
    v=$(ini_get "$BACKUP_DIR/kdeglobals" "$g" "$k")
    if [[ -n "$v" ]]; then kw kdeglobals "$g" "$k" "$v"; else kdel kdeglobals "$g" "$k"; fi
  done
  return 0
}

apply_cursor() {  # cursor: el de KDE o el que ya tenías
  [[ -n "$CURSOR_THEME" ]] || return 0
  plasma-apply-cursortheme "$CURSOR_THEME" >/dev/null 2>&1 || kw kcminputrc Mouse cursorTheme "$CURSOR_THEME"
  return 0
}

apply_look() {
  say "Colores, fuente, ventanas y barra de tareas"
  kw kdeglobals KDE widgetStyle Breeze
  plasma-apply-colorscheme BreezeDark >/dev/null 2>&1 || true      # fuerza la recarga
  plasma-apply-colorscheme "$SCHEME" >/dev/null 2>&1 || kw kdeglobals General ColorScheme "$SCHEME"
  kdel kdeglobals General AccentColor
  kdel kdeglobals General LastUsedCustomAccentColor
  kw kdeglobals General accentColorFromWallpaper "$AUTO"     # true = el acento sigue al fondo
  plasma-apply-desktoptheme default >/dev/null 2>&1 || true
  plasma-apply-desktoptheme "${PLASMA_STYLE:-minimo}" >/dev/null 2>&1 || true   # Minimo: tareas redondeadas; o el del tema
  if [[ "$S_ICONOS" != actual ]]; then
    if [[ ! -d "$D/icons/$ICON_THEME" && ! -d "$HOME/.icons/$ICON_THEME" && ! -d "/usr/share/icons/$ICON_THEME" && ! -d "/usr/local/share/icons/$ICON_THEME" ]]; then
      ICON_THEME=$ICON_FALLBACK
    fi
    kw kdeglobals Icons Theme "$ICON_THEME"
  fi
  apply_cursor

  if [[ "$S_FUENTE" == minimo && -s "$D/fonts/Minimo/Jost.ttf" ]]; then
    local F="Jost,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
    kw kdeglobals General font "$F"
    kw kdeglobals General menuFont "$F"
    kw kdeglobals General toolBarFont "Jost,9,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
    kw kdeglobals General smallestReadableFont "Jost,8,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
    kw kdeglobals WM activeFont "Jost,10,-1,5,500,0,0,0,0,0,0,0,0,0,0,1"
  elif [[ "$S_FUENTE" == actual ]]; then
    restore_desktop_fonts
  fi

  kw kwinrc org.kde.kdecoration2 BorderSize None
  kw kwinrc org.kde.kdecoration2 BorderSizeAuto false
  kw kwinrc org.kde.kdecoration2 ButtonsOnLeft ""
  kw kwinrc org.kde.kdecoration2 ButtonsOnRight "IAX"
  kw breezerc Common OutlineCloseButton false
  kw breezerc Common ShadowSize ShadowLarge
  kw breezerc Common ShadowStrength 140
  kw breezerc Windeco DrawTitleBarSeparator false
  kw breezerc Windeco DrawBorderOnMaximizedWindows false
  kw breezerc Windeco TitleAlignment AlignCenterFullWidth
  kw breezerc Windeco ButtonSize ButtonSmall

  kw ksplashrc KSplash Engine none
  kw ksplashrc KSplash Theme None
  kw klaunchrc BusyCursorSettings Bouncing false
  kw klaunchrc FeedbackStyle BusyCursor true          # cursor de «cargando» quieto: sabes que la app está abriendo
  kw klaunchrc FeedbackStyle TaskbarButton false

  if [[ -n "$WALL" ]]; then
    kwriteconfig6 --file kscreenlockerrc --group Greeter --key WallpaperPlugin org.kde.image
    kwriteconfig6 --file kscreenlockerrc --group Greeter --group Wallpaper --group org.kde.image --group General --key Image "file://$WALL"
  fi
  return 0
}

