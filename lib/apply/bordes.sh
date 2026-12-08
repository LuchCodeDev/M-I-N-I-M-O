#@ lib/apply/bordes.sh — Bordes de color en las ventanas (efecto «Rounded Corners» de KWin)
# Una línea fina alrededor de cada ventana, sin brillo, con cualquier tema y decoración. La dibuja el
# efecto de KWin «Rounded Corners» (github.com/matinlotfali/KDE-Rounded-Corners): no se puede instalar
# sin contraseña, así que es opcional, como Aurorae. Si falta, Minimo dice cómo instalarlo y guarda la
# configuración igual: se verá en cuanto lo instales y vuelvas a entrar.
FX_BORDES=kwin4_effect_shapecorners
# todas las claves que Minimo escribe en [Round-Corners] de kwinrc (para poder quitarlas)
BORDE_KEYS=(Size InactiveCornerRadius OutlineThickness InactiveOutlineThickness ActiveOutlineAlpha InactiveOutlineAlpha
            ActiveOutlineUseCustom InactiveOutlineUseCustom ActiveOutlineUsePalette InactiveOutlineUsePalette
            ActiveOutlinePalette InactiveOutlinePalette OutlineColor InactiveOutlineColor
            SecondOutlineThickness InactiveSecondOutlineThickness OuterOutlineThickness InactiveOuterOutlineThickness
            OutlineIsGradient InactiveOutlineIsGradient DisableOutlineMaximize DisableOutlineTile DisableOutlineFullScreen)

borde_valido() {  # no | tema | acento | color de la lista | #rrggbb
  case "$1" in
    no|tema|acento) return 0 ;;
    personalizado|auto) return 1 ;;
  esac
  [[ "$1" =~ ^#[0-9a-f]{6}$ || -n "$(find_by_key BORDE_COLORES "$1")" ]]
}
set_bordes() {  # --bordes no | tema | acento | un color del acento | #RRGGBB (o RRGGBB)
  local v; v=$(tr '[:upper:]' '[:lower:]' <<<"$1")
  [[ "$v" =~ ^[0-9a-f]{6}$ ]] && v="#$v"
  borde_valido "$v" || { msg "Valor no válido: $1"; exit 1; }
  S_BORDES=$v
}
borde_tipo() {  # el paso del asistente al que corresponde el valor guardado
  case "$S_BORDES" in no|tema|acento) echo "$S_BORDES" ;; *) echo color ;; esac
}

borde_rgb() {  # → «R,G,B» del borde (vacío con «no» y con «acento», que usa el color de Plasma)
  local c t i r
  case "$S_BORDES" in
    no|acento) return 0 ;;
    tema)
      t=$S_TONO; [[ "$t" == neutro ]] && t=pizarra
      read -r -a c <<<"${WPAL[$S_MODO:$t]}"
      # sin tono: una línea apenas más clara (oscuro) o más oscura (claro) que la ventana; con tono, de su color
      if [[ "$S_TONO" == neutro ]]; then i=1; [[ "$S_MODO" == claro ]] && i=4
      else i=2; [[ "$S_MODO" == claro ]] && i=7; fi
      hex2rgb "${c[$i]}" ;;
    \#*) hex2rgb "$S_BORDES" ;;
    *) r=$(row_of ACCENTS "$S_BORDES")
       if [[ "$S_MODO" == claro ]]; then field "$r" 8; else field "$r" 3; fi ;;
  esac
}

bordes_text() {  # cómo se ve la opción en el resumen (con su muestra de color)
  case "$S_BORDES" in
    no)     name_of BORDES no ;;
    acento) if [[ "$S_ACENTO" == auto ]]; then
              printf '%s%s%s  %s' "$(swatch_mini 214,168,92)" "$(swatch_mini 108,192,143)" "$(swatch_mini 111,163,224)" "$(name_of BORDES acento)"
            else printf '%s  %s' "$(swatch "$(swatch_for acento "$S_ACENTO")")" "$(name_of BORDES acento)"; fi ;;
    tema)   printf '%s  %s' "$(swatch "$(borde_rgb)")" "$(name_of BORDES tema)" ;;
    \#*)    printf '%s  %s' "$(swatch "$(borde_rgb)")" "$S_BORDES" ;;
    *)      printf '%s  %s' "$(swatch "$(borde_rgb)")" "$(name_of BORDE_COLORES "$S_BORDES")" ;;
  esac
}

efecto_bordes() {  # 0 si el efecto «Rounded Corners» está instalado
  local f
  for f in /usr/lib/*/qt6/plugins/kwin*/effects/plugins/"$FX_BORDES"* /usr/lib64/qt6/plugins/kwin*/effects/plugins/"$FX_BORDES"* \
           /usr/lib/qt6/plugins/kwin*/effects/plugins/"$FX_BORDES"*; do
    [[ -e "$f" ]] && return 0
  done
  [[ -n "$(find /usr/lib* -path '*kwin*/effects/plugins*' -name "$FX_BORDES*" -print -quit 2>/dev/null)" ]]
}

OS_RELEASE=/etc/os-release   # de aquí salen la distribución (ID, ID_LIKE)
EF_TIPO=""; EF_CMDS=(); EF_INTENTADO=""; EF_RECIEN=""; INSTALAR_EFECTO=0
efecto_plan() {  # → EF_TIPO (sudo | ayudante | aur | sin-sudo | enlace) y EF_CMDS: los comandos exactos que se ejecutarían
  local id="" like="" x="" pkg h
  if [[ -r "$OS_RELEASE" ]]; then
    id=$(sed -n 's/^ID=//p' "$OS_RELEASE" | tr -d "\"'"); like=$(sed -n 's/^ID_LIKE=//p' "$OS_RELEASE" | tr -d "\"'")
  fi
  [[ "${XDG_SESSION_TYPE:-}" == x11 ]] && x="-x11"
  EF_CMDS=()
  case " $id $like " in
    *" neon "*|*" ubuntu "*)
      pkg="kwin-effect-roundcorners$x"; [[ " $id $like " == *" neon "* ]] && pkg+="-neon"
      command -v add-apt-repository >/dev/null || EF_CMDS+=("sudo apt install -y software-properties-common")
      EF_CMDS+=("sudo add-apt-repository -y ppa:matinlotfali/kde-rounded-corners" "sudo apt update" "sudo apt install -y $pkg")
      EF_TIPO=sudo ;;
    *" fedora "*)
      EF_CMDS=("sudo dnf copr enable -y matinlotfali/KDE-Rounded-Corners" "sudo dnf install -y kwin-effect-roundcorners$x")
      EF_TIPO=sudo ;;
    *" arch "*)
      EF_TIPO=aur
      for h in paru yay; do   # el ayudante de AUR pide la contraseña él mismo; nunca «sudo pacman» para AUR
        if command -v "$h" >/dev/null; then EF_CMDS=("$h -S --needed kwin-effect-rounded-corners$x-git"); EF_TIPO=ayudante; break; fi
      done ;;
    *) EF_TIPO=enlace ;;
  esac
  [[ "$EF_TIPO" == sudo ]] && ! command -v sudo >/dev/null && EF_TIPO=sin-sudo
  return 0
}
efecto_desinstalar() {  # el comando para quitar el paquete (Minimo no lo desinstala)
  efecto_plan
  case "$EF_TIPO" in
    sudo|sin-sudo) if [[ "${EF_CMDS[-1]}" == *dnf* ]]; then echo "sudo dnf remove ${EF_CMDS[-1]##* }"; else echo "sudo apt remove ${EF_CMDS[-1]##* }"; fi ;;
    ayudante|aur) echo "sudo pacman -R kwin-effect-rounded-corners$([[ "${XDG_SESSION_TYPE:-}" == x11 ]] && echo -x11)-git" ;;
    *) echo "https://github.com/matinlotfali/KDE-Rounded-Corners" ;;
  esac
}
efecto_nota_desinstalar() {  # al deshacer Minimo: el paquete del efecto se queda; así se quita
  efecto_bordes || return 0
  printf "$(T '  El efecto «Rounded Corners» sigue instalado (Minimo no quita paquetes). Para quitarlo: %s\n')" "$(efecto_desinstalar)"
}
bordes_comando() {  # cómo instalarlo a mano, en una línea
  efecto_plan
  case "$EF_TIPO" in
    sudo|sin-sudo|ayudante) local c o=""; for c in "${EF_CMDS[@]}"; do o+="${o:+ && }$c"; done; echo "$o" ;;
    aur)    echo "AUR: kwin-effect-rounded-corners$([[ "${XDG_SESSION_TYPE:-}" == x11 ]] && echo -x11)-git (paru -S, yay -S o pamac build)" ;;
    *)      echo "https://github.com/matinlotfali/KDE-Rounded-Corners" ;;
  esac
}
efecto_instalar() {  # corre solo los comandos del plan; sudo (o el ayudante de AUR) pide la contraseña en la terminal
  local c a
  EF_INTENTADO=1
  say "Instalando el efecto «Rounded Corners»"
  for c in "${EF_CMDS[@]}"; do
    printf '   %s$ %s%s\n' "$DIM" "$c" "$R"
    read -r -a a <<<"$c"
    if ! "${a[@]}"; then
      warn "No se pudo instalar el efecto (falló: $c)."
      warn "Tu elección queda guardada: los bordes aparecerán al instalarlo y volver a entrar."
      return 1
    fi
  done
  if efecto_bordes; then EF_RECIEN=1; msg "   Efecto instalado."; return 0; fi
  warn "El paquete se instaló, pero no encuentro el efecto; cierra sesión, vuelve a entrar y ejecuta Reconfigurar."
  return 1
}
ofrecer_efecto() {  # paso de bordes: si falta el efecto, ofrece instalarlo; decides tú y por defecto es «no»
  local ok
  [[ "$S_BORDES" != no ]] || return 0
  efecto_bordes && return 0
  efecto_plan
  echo
  case "$EF_TIPO" in
    sudo|ayudante)
      printf "$(T '   Los bordes necesitan el efecto «Rounded Corners». Se ejecutará:\n')"
      printf '      %s\n' "${EF_CMDS[@]}"
      printf "$(T '\n   ¿Instalarlo ahora? Te pedirá tu contraseña de administrador. [s/N] ')"
      read -r ok || ok=""
      if [[ "$ok" =~ ^[sSyY] ]]; then
        efecto_instalar || true
        [[ -n "$EF_RECIEN" ]] && msg "   Los bordes se aplican al terminar; se verán del todo al cerrar sesión y volver a entrar."
      else
        msg "   De acuerdo, no se instala. Tu elección queda guardada: los bordes aparecerán cuando instales el efecto."
      fi ;;
    *)
      printf "$(T '   Los bordes necesitan el efecto «Rounded Corners». Instálalo con:\n')"
      printf '      %s\n' "$(bordes_comando)"
      [[ "$EF_TIPO" == sin-sudo ]] && msg "   (No encontré sudo: ejecútalo como administrador.)"
      msg "   Tu elección queda guardada: los bordes aparecerán al instalarlo y volver a entrar." ;;
  esac
  printf "$(T '   %sEnter para seguir%s ')" "$DIM" "$R"; read -r ok || true
  return 0
}

bordes_recargar() {  # aplica al momento: carga o descarga el efecto según kwinrc
  if [[ "$(kr kwinrc Plugins "${FX_BORDES}Enabled")" == true ]]; then
    "$QDBUS" org.kde.KWin /Effects org.kde.kwin.Effects.reconfigureEffect "$FX_BORDES" >/dev/null 2>&1 || true
    "$QDBUS" org.kde.KWin /Effects org.kde.kwin.Effects.loadEffect "$FX_BORDES" >/dev/null 2>&1 || true
  else
    "$QDBUS" org.kde.KWin /Effects org.kde.kwin.Effects.unloadEffect "$FX_BORDES" >/dev/null 2>&1 || true
  fi
  return 0
}

bordes_quitar() {  # vuelve a como estaba antes de Minimo: tus valores si los tenías, si no se borran
  local k v
  for k in "${BORDE_KEYS[@]}"; do
    v=$(ini_get "$BACKUP_DIR/kwinrc" Round-Corners "$k")
    if [[ -n "$v" ]]; then kw kwinrc Round-Corners "$k" "$v"; else kdel kwinrc Round-Corners "$k"; fi
  done
  v=$(ini_get "$BACKUP_DIR/kwinrc" Plugins "${FX_BORDES}Enabled")
  kw kwinrc Plugins "${FX_BORDES}Enabled" "${v:-false}"
  return 0
}

apply_bordes() {
  if [[ "$S_BORDES" == no ]]; then
    # «como KDE»: solo se deshace si antes los había puesto Minimo
    [[ -n "$APPLIED_BORDES" && "$APPLIED_BORDES" != no ]] || return 0
    say "Bordes de ventana · $(name_of BORDES no)"
    bordes_quitar; bordes_recargar
    return 0
  fi
  say "Bordes de ventana · $(bordes_text)"
  local G=Round-Corners rgb pal=false custom=true
  rgb=$(borde_rgb)
  if [[ "$S_BORDES" == acento ]]; then pal=true; custom=false; rgb=$ACC; fi   # sigue al acento, también al automático
  kw kwinrc "$G" Size 10
  kw kwinrc "$G" InactiveCornerRadius 10
  kw kwinrc "$G" OutlineThickness 1.5
  kw kwinrc "$G" InactiveOutlineThickness 1
  kw kwinrc "$G" ActiveOutlineAlpha 255
  kw kwinrc "$G" InactiveOutlineAlpha 110
  kw kwinrc "$G" ActiveOutlineUseCustom "$custom"
  kw kwinrc "$G" InactiveOutlineUseCustom "$custom"
  kw kwinrc "$G" ActiveOutlineUsePalette "$pal"
  kw kwinrc "$G" InactiveOutlineUsePalette "$pal"
  kw kwinrc "$G" ActiveOutlinePalette 12       # QPalette::Highlight: el color de acento
  kw kwinrc "$G" InactiveOutlinePalette 12
  kw kwinrc "$G" OutlineColor "$rgb"
  kw kwinrc "$G" InactiveOutlineColor "$rgb"
  kw kwinrc "$G" SecondOutlineThickness 0      # sin segunda línea ni brillo: solo el borde
  kw kwinrc "$G" InactiveSecondOutlineThickness 0
  kw kwinrc "$G" OuterOutlineThickness 0
  kw kwinrc "$G" InactiveOuterOutlineThickness 0
  kw kwinrc "$G" OutlineIsGradient false
  kw kwinrc "$G" InactiveOutlineIsGradient false
  kw kwinrc "$G" DisableOutlineMaximize true
  kw kwinrc "$G" DisableOutlineTile true
  kw kwinrc "$G" DisableOutlineFullScreen true
  kw kwinrc Plugins "${FX_BORDES}Enabled" true
  # --instalar-efecto: sin preguntar, pero solo si lo pediste (nunca con sudo por tu cuenta)
  if ! efecto_bordes && [[ "$INSTALAR_EFECTO" -eq 1 && -z "$EF_INTENTADO" ]]; then
    efecto_plan
    if [[ "$EF_TIPO" == sudo || "$EF_TIPO" == ayudante ]]; then efecto_instalar || true; fi
  fi
  if efecto_bordes; then
    bordes_recargar
    [[ -n "$EF_RECIEN" ]] && msg "   El efecto «Rounded Corners» se cargará del todo al cerrar sesión y volver a entrar."
  else
    warn "Falta el efecto «Rounded Corners» de KWin, que dibuja los bordes. Instálalo con:"
    printf '      %s\n' "$(bordes_comando)"
    warn "Tu elección queda guardada: los bordes aparecerán al instalarlo y volver a entrar."
  fi
  return 0
}
