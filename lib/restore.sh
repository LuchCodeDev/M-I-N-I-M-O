#@ lib/restore.sh — Restaurar la copia y restablecer de fábrica
# =========================================================================================
#  Restaurar y restablecer
# =========================================================================================
do_restore() {
  if [[ ! -d "$BACKUP_DIR" ]]; then msg "  No hay copia de antes de Minimo."; return 0; fi
  say "Volviendo a tu configuración de antes de Minimo"
  APLICANDO=restaurar
  fondo_vigia false
  shell_stop
  local list=() f
  if [[ -f "$BACKUP_DIR/.archivos" ]]; then mapfile -t list < "$BACKUP_DIR/.archivos"; fi
  for f in "${FILES[@]}"; do
    if [[ -f "$BACKUP_DIR/$f" ]]; then
      cp "$BACKUP_DIR/$f" "$HOME/.config/$f"
    elif printf '%s\n' "${list[@]}" | grep -qx "$f"; then
      rm -f "$HOME/.config/$f"          # no existía antes de Minimo
    fi
  done
  for f in "$XG/dolphin/dolphinui.rc" "$XG/konsole/konsoleui.rc" "$XG/konsole/sessionui.rc"; do
    if is_ours "$f"; then rm -f "$f"; fi
    if [[ -f "$BACKUP_DIR/kxmlgui5/${f#"$XG"/}" && ! -e "$f" ]]; then cp -p "$BACKUP_DIR/kxmlgui5/${f#"$XG"/}" "$f"; fi
  done
  # sin copia de kwinrc (versiones antiguas) los bordes de Minimo se quitan a mano
  if [[ ! -f "$BACKUP_DIR/kwinrc" && -f "$HOME/.config/kwinrc" && -n "$APPLIED_BORDES" && "$APPLIED_BORDES" != no ]]; then
    for f in "${BORDE_KEYS[@]}"; do kdel kwinrc Round-Corners "$f"; done
    kdel kwinrc Plugins "${FX_BORDES}Enabled"
  fi
  remove_entornos
  rm -rf -- "$CONF_DIR"
  remove_minimo_files
  bordes_recargar                                              # kwinrc ya es el tuyo: el efecto como estaba
  local ct; ct=$(kr kcminputrc Mouse cursorTheme)              # tu cursor de antes (o el de KDE)
  plasma-apply-cursortheme "${ct:-breeze_cursors}" >/dev/null 2>&1 || true
  shell_start
  "$QDBUS" org.kde.KWin /KWin reconfigure 2>/dev/null || true
  APLICANDO=""
  efecto_nota_desinstalar
  msg "  Hecho. Cierra sesión y vuelve a entrar para verlo completo."
}

do_factory() {
  header
  printf "$(T '\n   %sRestablecer KDE Plasma de fábrica%s\n\n')" "$B" "$R"
  printf "$(T '   Vuelve como en una instalación nueva: apariencia, panel, escritorio,\n')"
  printf "$(T '   efectos, atajos, mouse y touchpad, energía, Dolphin y Konsole.\n\n')"
  printf "$(T '   %sSe conserva:%s tus archivos, idioma, distribución del teclado,\n')" "$B" "$R"
  printf "$(T '   pantallas, contraseñas (KWallet), Wi-Fi, tus programas y sus datos.\n\n')"
  printf "$(T '   %sNada se borra:%s todo se mueve a una carpeta de respaldo.\n')" "$B" "$R"
  printf "$(T '   %sCierra Dolphin y otras apps de KDE antes de seguir.%s\n\n')" "$DIM" "$R"
  if [[ "${YES:-0}" -ne 1 ]]; then
    printf "$(T '   Escribe RESTABLECER para continuar: ')"
    local ok; read -r ok || ok=""
    [[ "$ok" == "RESTABLECER" || "$ok" == "RESET" ]] || { msg "   Cancelado. No se cambió nada."; return 0; }
  fi

  local BK n=1; BK="$HOME/kde-respaldo-$(date +%Y%m%d-%H%M%S)"
  while [[ -e "$BK" ]]; do BK="$HOME/kde-respaldo-$(date +%Y%m%d-%H%M%S)-$n"; n=$((n + 1)); done   # nunca encima de otro
  mkdir -p "$BK/.config" "$BK/.local/share"
  APLICANDO=fabrica; FABRICA_BK=$BK
  say "Moviendo tu configuración a $BK"
  local CFG=(kdeglobals kwinrc kwinrulesrc plasmarc plasmashellrc plasma-org.kde.plasma.desktop-appletsrc
     plasmanotifyrc kscreenlockerrc ksplashrc klaunchrc breezerc kcminputrc kglobalshortcutsrc kded5rc kded6rc
     ksmserverrc krunnerrc kactivitymanagerdrc kactivitymanagerd-statsrc kactivitymanagerd-pluginsrc
     systemsettingsrc dolphinrc konsolerc kiorc kservicemenurc powerdevilrc powermanagementprofilesrc
     Trolltech.conf gtkrc gtkrc-2.0 gtk-3.0/settings.ini gtk-4.0/settings.ini xsettingsd kdedefaults minimo)
  local DATA=(kxmlgui5 color-schemes/Minimo.colors color-schemes/MinimoClaro.colors konsole/Minimo.profile
     konsole/Minimo.colorscheme plasma/plasmoids/org.minimo.clock plasma/plasmoids/org.minimo.monitor plasma/desktoptheme/minimo
     wallpapers/Minimo fonts/Minimo minimo sounds/minimo-cristal sounds/minimo-madera
     kwin/effects/minimo_ventanas kwin/effects/minimo_minimizar kwin/effects/minimo_menus
     plasma/wallpapers/org.minimo.fondo aurorae/themes/MinimoCirculos plasma/plasmoids/org.minimo.entornos)
  mapfile -t -O "${#DATA[@]}" DATA < <(tema_archivos)          # estilos y decoraciones de los temas
  mapfile -t -O "${#DATA[@]}" DATA < <(iconos_archivos)        # Colloid, Tela Circle o Kora de Minimo

  restore_folder_colors
  rm -f "$HOME/.config/autostart/minimo-ajuste-inicial.desktop"; efecto_vigia false
  dolphin_fast false
  bashrc_block false
  fondo_vigia false
  KGA_PARADO=1; systemctl --user stop plasma-kglobalaccel 2>/dev/null || true
  shell_stop
  local f
  for f in "${CFG[@]}"; do
    if [[ -e "$HOME/.config/$f" ]]; then mkdir -p "$BK/.config/$(dirname "$f")"; mv "$HOME/.config/$f" "$BK/.config/$f"; fi
  done
  for f in "${DATA[@]}"; do
    [[ -n "$f" && "$f" != /* && "$f" != *..* ]] || continue        # nunca ~/.local/share entero
    if [[ -e "$D/$f" ]]; then mkdir -p "$BK/.local/share/$(dirname "$f")"; mv "$D/$f" "$BK/.local/share/$f"; fi
  done
  local ic rel
  for ic in "$D/icons/hicolor/scalable/apps/"minimo-menu-* "$D/icons/hicolor/scalable/apps/"minimo-entorno-* \
            "$D/icons/hicolor/256x256/apps/"minimo-menu-*; do
    if [[ -e "$ic" ]]; then
      rel=${ic%/*}; rel=${rel#"$D/"}; mkdir -p "$BK/.local/share/$rel"; mv "$ic" "$BK/.local/share/$rel/"
    fi
  done
  # lo que Minimo descargó también va al respaldo (si ya era tuyo, no se toca)
  if was_downloaded papirus; then
    for ic in Papirus Papirus-Dark; do
      if [[ -d "$D/icons/$ic" ]]; then mkdir -p "$BK/.local/share/icons"; mv "$D/icons/$ic" "$BK/.local/share/icons/"; fi
    done
  fi
  if was_downloaded papirus-folders && [[ -e "$HOME/.local/bin/papirus-folders" ]]; then
    mkdir -p "$BK/.local/bin"; mv "$HOME/.local/bin/papirus-folders" "$BK/.local/bin/"
  fi
  rm -rf -- "$ICONOS_CACHE" "$TEMA_CACHE"; rmdir "${TEMA_CACHE%/*}" 2>/dev/null || true
  rm -rf "$HOME/.cache/plasmashell" "$HOME/.cache/plasma_theme_"* "$HOME/.cache/plasma-svgelements"* \
         "$HOME/.cache/icon-cache.kcache" "$HOME/.cache/ksycoca6"* 2>/dev/null || true
  kbuildsycoca6 >/dev/null 2>&1 || true
  systemctl --user start plasma-kglobalaccel 2>/dev/null || true; KGA_PARADO=0
  shell_start
  APLICANDO=""
  "$QDBUS" org.kde.KWin /KWin reconfigure 2>/dev/null || true

  say "Plasma restablecido"
  msg "  Tu respaldo está en: $BK"
  msg "  Para recuperarlo:    cp -a \"$BK/.\" ~/   y luego cierra sesión."
  efecto_nota_desinstalar
  if [[ $INTERACTIVE -eq 1 && "${YES:-0}" -ne 1 ]]; then
    printf "$(T '\n   ¿Cerrar sesión ahora para terminar? [S/n] ')"
    local ok; read -r ok || ok=""
    if [[ ! "$ok" =~ ^[nN] ]]; then
      "$QDBUS" org.kde.Shutdown /Shutdown org.kde.Shutdown.logout 2>/dev/null \
        || "$QDBUS" org.kde.ksmserver /KSMServer logout 0 0 0 2>/dev/null \
        || msg "  Cierra sesión manualmente."
    fi
  else
    msg "  Cierra sesión y vuelve a entrar para terminar."
  fi
}

