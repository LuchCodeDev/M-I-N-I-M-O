#@ lib/apply/apps.sh — Konsole y Dolphin
apply_konsole() {
  say "Terminal Minimo"
  save_user_xmlgui "$XG/konsole/konsoleui.rc"
  save_user_xmlgui "$XG/konsole/sessionui.rc"
  write_file "$XG/konsole/konsoleui.rc" konsoleui.rc       # barras de herramientas ocultas
  write_file "$XG/konsole/sessionui.rc" sessionui.rc
  konsole_font
  kw konsolerc "Desktop Entry" DefaultProfile Minimo.profile
  kw konsolerc MainWindow MenuBar Disabled
  kdel konsolerc MainWindow State
  kw konsolerc TabBar TabBarVisibility ShowTabBarWhenNeeded
  kw konsolerc TabBar SearchTabsButton HideSearchTabsButton
  kw konsolerc TabBar CloseTabButton OnTabBar
  kw konsolerc SplitView SplitViewVisibility ShowSplitHeaderWhenNeeded
  return 0
}

konsole_font() {  # tipografía del perfil Minimo de Konsole: Mononoki o la que ya usabas
  local P="$D/konsole/Minimo.profile" font="" prev fam
  [[ -f "$P" ]] || return 0
  fam=$(mononoki_family)
  if [[ "$S_FUENTE_TERM" == mononoki && -n "$fam" ]]; then
    font="$fam,11,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
  else
    # tu perfil de antes de Minimo (copia de konsolerc); sin él, Konsole usa la monoespaciada del sistema
    prev=$(ini_get "$BACKUP_DIR/konsolerc" "Desktop Entry" DefaultProfile)
    [[ -n "$prev" && "$prev" != Minimo.profile ]] && font=$(ini_get "$D/konsole/$prev" Appearance Font)
  fi
  sed -i '/^Font=/d' "$P"
  if [[ -n "$font" ]]; then sed -i "s|^\[Appearance\]\$|[Appearance]\nFont=$font|" "$P"; fi
  return 0
}

breeze_dolphin_exception() {  # true = ocultar barra de título de Dolphin, false = mostrarla
  local i=0 g pat
  while true; do
    g="Windeco Exception $i"
    pat=$(kr breezerc "$g" ExceptionPattern)
    if [[ -z "$pat" && -z "$(kr breezerc "$g" Enabled)$(kr breezerc "$g" ExceptionType)" ]]; then
      [[ "$1" == true ]] || return 0
      break
    fi
    [[ "$pat" == "(dolphin)" ]] && break
    i=$((i+1))
  done
  kw breezerc "$g" ExceptionPattern "(dolphin)"
  kw breezerc "$g" ExceptionType 0
  kw breezerc "$g" HideTitleBar true
  kw breezerc "$g" Mask 0
  kw breezerc "$g" BorderSize 0
  kw breezerc "$g" Enabled "$1"
  return 0
}

close_dolphin() {  # Dolphin abierto guarda su disposición vieja al cerrarse; se cierra antes con cuidado
  pgrep -x dolphin >/dev/null 2>&1 || return 0
  local ok="" svc i
  if [[ $INTERACTIVE -eq 1 && "${YES:-0}" -ne 1 ]]; then
    printf "$(T '   Dolphin está abierto. ¿Cerrarlo ahora para aplicar el diseño? [S/n] ')"
    read -r ok || ok=""
  fi
  if [[ "$ok" =~ ^[nN] ]]; then
    warn "Cierra Dolphin y vuelve a elegir Reconfigurar para ver el diseño completo."; return 0
  fi
  for svc in $("$QDBUS" 2>/dev/null | grep -oE 'org\.kde\.dolphin-[0-9]+' || true); do
    "$QDBUS" "$svc" /MainApplication quit >/dev/null 2>&1 || true     # cierre normal, como con Ctrl+Q
  done
  for i in $(seq 1 20); do pgrep -x dolphin >/dev/null 2>&1 || break; sleep 0.5; done
  if pgrep -x dolphin >/dev/null 2>&1; then
    warn "Dolphin sigue abierto (quizá pide confirmar). Ciérralo y vuelve a elegir Reconfigurar."
  fi
  return 0
}

oneshot_fix() {  # al próximo inicio de sesión, borra la disposición guardada de Konsole/Dolphin una sola vez
  local dir="$HOME/.config/autostart" sh="$D/minimo/ajuste-inicial.sh"
  mkdir -p "$dir" "$D/minimo"
  cat > "$sh" <<'SHEOF'
#!/bin/sh
kwriteconfig6 --file konsolerc --group MainWindow --key State --delete
kwriteconfig6 --file dolphinrc --group MainWindow --key State --delete
rm -f "$HOME/.config/autostart/minimo-ajuste-inicial.desktop" "$0"
SHEOF
  printf '[Desktop Entry]\nType=Application\nName=Minimo (ajuste inicial)\nExec=sh "%s"\nNoDisplay=true\nX-KDE-autostart-phase=1\n' \
    "$(printf '%s' "$sh" | sed 's/[\\"`$]/\\&/g')" > "$dir/minimo-ajuste-inicial.desktop"
  return 0
}

dolphin_fast() {  # true: Dolphin queda precargado en memoria al iniciar sesión, así abre rápido; false: se quita
  local auto="$HOME/.config/autostart/minimo-dolphin.desktop"
  if [[ "$1" == true ]]; then
    command -v dolphin >/dev/null || return 0
    mkdir -p "$HOME/.config/autostart"
    printf '[Desktop Entry]\nType=Application\nName=Minimo — Dolphin\nExec=dolphin --daemon\nNoDisplay=true\nX-KDE-autostart-phase=2\nX-Minimo=1\n' > "$auto"
    if command -v pgrep >/dev/null && ! pgrep -u "$(id -u)" -f '^dolphin --daemon' >/dev/null 2>&1; then
      if command -v setsid >/dev/null; then setsid -f dolphin --daemon >/dev/null 2>&1 </dev/null 9>&- || true; fi
    fi
  else
    rm -f "$auto"
    if command -v pkill >/dev/null; then pkill -u "$(id -u)" -f '^dolphin --daemon$' 2>/dev/null || true; fi
  fi
  return 0
}

apply_dolphin() {
  say "Dolphin · $(name_of DOLPHINS "$S_DOLPHIN")"
  close_dolphin
  local RC="$XG/dolphin/dolphinui.rc"
  save_user_xmlgui "$RC"
  if is_ours "$RC"; then rm -f "$RC"; fi
  kdel dolphinrc MainWindow State
  dolphin_fast true                                    # precargado: la primera apertura ya no espera
  case "$S_DOLPHIN" in
    minimal)
      kw dolphinrc General RememberOpenedTabs false      # abre al instante en tu carpeta, sin recargar pestañas viejas
      write_file "$RC" dolphin.minimal.rc
      kw dolphinrc MainWindow MenuBar Disabled
      kw dolphinrc General ShowStatusBar Small
      kw dolphinrc General ShowZoomSlider false
      breeze_dolphin_exception false ;;
    kde)
      if [[ -f "$BACKUP_DIR/kxmlgui5/dolphin/dolphinui.rc" && ! -e "$RC" ]]; then
        cp -p "$BACKUP_DIR/kxmlgui5/dolphin/dolphinui.rc" "$RC"    # vuelve tu barra personalizada
      fi
      kdel dolphinrc MainWindow MenuBar
      kdel dolphinrc General RememberOpenedTabs
      kdel dolphinrc General ShowStatusBar
      kdel dolphinrc General ShowZoomSlider
      breeze_dolphin_exception false ;;
  esac
  return 0
}

