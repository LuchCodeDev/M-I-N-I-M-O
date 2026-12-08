#@ lib/apply/buttons.sh — Logo de la distribución y botones Aurorae
distro_logo() {  # el logotipo oficial que declara tu distribución (/etc/os-release → LOGO)
  local logo="" n found
  if [[ -r /etc/os-release ]]; then
    logo=$(grep -E '^LOGO=' /etc/os-release | head -n1 | cut -d= -f2- | tr -d "\"'" || true)
  fi
  for n in "$logo" distributor-logo start-here; do
    [[ "$n" =~ ^[A-Za-z0-9._-]+$ ]] || continue
    found=$(find /usr/share/icons /usr/share/pixmaps "$D/icons" "$HOME/.icons" -name "$n.*" -print -quit 2>/dev/null || true)
    if [[ -n "$found" ]]; then echo "$n"; return 0; fi
  done
  echo "start-here-kde-symbolic"
  return 0
}

aurorae_lib() {  # el motor de decorados de tu Plasma (cambia de nombre según la versión)
  local f best=""
  for f in /usr/lib/*/qt6/plugins/org.kde.kdecoration*/*aurorae*.so /usr/lib64/qt6/plugins/org.kde.kdecoration*/*aurorae*.so \
           /usr/lib/qt6/plugins/org.kde.kdecoration*/*aurorae*.so; do
    [[ -e "$f" ]] || continue
    if [[ -z "$best" || "$f" == *v2* ]]; then best=$(basename "$f" .so); fi
  done
  echo "$best"
}

apply_buttons() {
  say "Botones de ventana · $(name_of "$(botones_arr)" "$S_BOTONES")"
  local lib="" A="$D/aurorae/themes/MinimoCirculos"
  if [[ "$S_BOTONES" != breeze ]]; then
    lib=$(aurorae_lib)
    if [[ -z "$lib" ]]; then warn "Tu Plasma no tiene el motor de decorados Aurorae; se mantienen los botones actuales."; fi
  fi
  if [[ "$S_BOTONES" == breeze && -n "${TEMA_DECO:-}" ]]; then   # «Los del tema»: la decoración del tema
    lib=$(aurorae_lib)
    if [[ -n "$lib" ]]; then
      kw kwinrc org.kde.kdecoration2 library "$lib"
      kw kwinrc org.kde.kdecoration2 theme "__aurorae__svg__$TEMA_DECO"
      return 0
    fi
    warn "Tu Plasma no tiene el motor de decorados Aurorae; las ventanas usan los botones de KDE."
  fi
  if [[ -z "$lib" ]]; then
    kw kwinrc org.kde.kdecoration2 library org.kde.breeze
    kw kwinrc org.kde.kdecoration2 theme Breeze
    return 0
  fi
  rm -rf -- "$A"
  write_file "$A/metadata.desktop"     aur.metadata.desktop
  write_file "$A/decoration.svg"       aur.decoration.svg
  local b pre=aur                        # «discretos»: íconos grises sin círculo; «color»: círculos
  [[ "$S_BOTONES" == discreto ]] && pre=aur.icon
  for b in close minimize maximize restore; do write_file "$A/$b.svg" "$pre.$b.svg"; done
  write_file "$A/MinimoCirculosrc"     aur.rc
  kw kwinrc org.kde.kdecoration2 library "$lib"
  kw kwinrc org.kde.kdecoration2 theme __aurorae__svg__MinimoCirculos
  return 0
}

