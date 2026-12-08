#@ lib/apply/bordes.sh — Bordes de color en las ventanas (efecto «Rounded Corners» de KWin)
# Una línea fina alrededor de cada ventana, sin brillo, con cualquier tema y decoración. La dibuja el
# efecto de KWin «Rounded Corners» (github.com/matinlotfali/KDE-Rounded-Corners): no se puede instalar
# sin contraseña, así que es opcional, como Aurorae. Si falta, Minimo dice cómo instalarlo y guarda la
# configuración igual: se verá en cuanto lo instales y vuelvas a entrar.
# El arcoíris y el parpadeo no existen en el efecto original: Minimo compila su propia versión (el
# código del autor, en un commit fijo, más assets/rounded-corners/minimo-animado.patch) en
# ~/.cache/minimo/efecto-bordes y la instala con tu contraseña, solo si aceptas.
FX_BORDES=kwin4_effect_shapecorners
# todas las claves que Minimo escribe en [Round-Corners] de kwinrc (para poder quitarlas)
BORDE_KEYS=(Size InactiveCornerRadius OutlineThickness InactiveOutlineThickness ActiveOutlineAlpha InactiveOutlineAlpha
            ActiveOutlineUseCustom InactiveOutlineUseCustom ActiveOutlineUsePalette InactiveOutlineUsePalette
            ActiveOutlinePalette InactiveOutlinePalette OutlineColor InactiveOutlineColor
            SecondOutlineThickness InactiveSecondOutlineThickness OuterOutlineThickness InactiveOuterOutlineThickness
            OutlineIsGradient InactiveOutlineIsGradient DisableOutlineMaximize DisableOutlineTile DisableOutlineFullScreen
            OutlineRainbow OutlineRainbowPeriod OutlineRainbowSaturation OutlinePulse OutlinePulsePeriod OutlinePulseMin
            AnimateInactiveOutline)

borde_valido() {  # no | tema | acento | color de la lista | #rrggbb
  case "$1" in
    no|tema|acento|arcoiris) return 0 ;;
    personalizado|auto) return 1 ;;
  esac
  [[ "$1" =~ ^#[0-9a-f]{6}$ || -n "$(find_by_key BORDE_COLORES "$1")" ]]
}
set_bordes() {  # --bordes no | tema | acento | arcoiris | un color del acento | #RRGGBB (o RRGGBB)
  local v; v=$(tr '[:upper:]' '[:lower:]' <<<"$1")
  [[ "$v" =~ ^[0-9a-f]{6}$ ]] && v="#$v"
  borde_valido "$v" || { msg "Valor no válido: $1"; exit 1; }
  S_BORDES=$v
}
borde_tipo() {  # el paso del asistente al que corresponde el valor guardado
  case "$S_BORDES" in no|tema|acento|arcoiris) echo "$S_BORDES" ;; *) echo color ;; esac
}

borde_rgb() {  # → «R,G,B» del borde (vacío con «no», «acento» y «arcoiris», que usan el color de Plasma)
  local c t i r
  case "$S_BORDES" in
    no|acento|arcoiris) return 0 ;;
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

bordes_animados() { [[ "$S_BORDES" != no && ( "$S_BORDES" == arcoiris || "$S_PARPADEO" == si ) ]]; }
arcoiris_periodo() {  # segundos por vuelta del arcoíris (0 = quieto)
  case "$S_ARCOIRIS" in lento) echo 20 ;; medio) echo 8 ;; rapido) echo 3 ;; *) echo 0 ;; esac
}
bordes_text() {  # cómo se ve la opción en el resumen: muestra, color · movimiento · animación
  local m a; m=$(name_of PARPADEOS "$S_PARPADEO"); m=${m,}; a=$(name_of ARCOIRIS "$S_ARCOIRIS"); a=${a,}
  case "$S_BORDES" in
    no) name_of BORDES no; return 0 ;;
    arcoiris)
      printf '%s%s%s  %s · %s · %s' "$(swatch_mini 236,150,150)" "$(swatch_mini 150,220,160)" "$(swatch_mini 150,170,236)" \
        "$(name_of BORDES arcoiris)" "$a" "$m"
      return 0 ;;
  esac
  printf '%s · %s' "$(bordes_color_text)" "$m"
}
bordes_color_text() {
  case "$S_BORDES" in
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

# --- La versión animada que compila Minimo (arcoíris y parpadeo) ---------------------------------
EA_REPO=https://github.com/matinlotfali/KDE-Rounded-Corners.git
EA_COMMIT=ad2247d8aff70db42d6485ffa767172db565bec1     # el código del autor sobre el que se aplica el parche
EA_DIR="$HOME/.cache/minimo/efecto-bordes"              # código, parche y compilación (sin contraseña)
# shellcheck disable=SC2088  # «~» se escribe tal cual en los comandos que se muestran; se expande al ejecutarlos
EA_DIR_TXT='~/.cache/minimo/efecto-bordes'
EA_CONF="$CONF_DIR/efecto-bordes.conf"                  # la versión de KWin para la que se compiló
EA_SHADERS=/usr/share                                    # donde cmake instala shaders (kwin*/shaders/shapecorners.frag)
EA_TIPO=""; EA_CMDS=()
efecto_animado() {  # 0 si el efecto instalado es la versión de Minimo (su shader conoce «animTime»)
  local f
  for f in "$EA_SHADERS"/kwin*/shaders/shapecorners*.frag; do
    [[ -f "$f" ]] && grep -q animTime "$f" 2>/dev/null && return 0
  done
  return 1
}
efecto_paquetes() {  # → los paquetes del efecto original instalados (PPA, Copr o AUR): hay que quitarlos antes
  local p
  if command -v dpkg-query >/dev/null; then
    for p in kwin-effect-roundcorners kwin-effect-roundcorners-x11 kwin-effect-roundcorners-neon kwin-effect-roundcorners-x11-neon; do
      [[ "$(dpkg-query -W -f='${Status}' "$p" 2>/dev/null)" == *"install ok installed"* ]] && echo "$p"
    done
  elif command -v rpm >/dev/null; then
    for p in kwin-effect-roundcorners kwin-effect-roundcorners-x11; do rpm -q "$p" >/dev/null 2>&1 && echo "$p"; done
  elif command -v pacman >/dev/null; then
    for p in kwin-effect-rounded-corners-git kwin-effect-rounded-corners-x11-git; do pacman -Q "$p" >/dev/null 2>&1 && echo "$p"; done
  fi
  return 0
}
efecto_animado_plan() {  # → EA_TIPO (sudo | sin-sudo | enlace) y EA_CMDS: lo que se ejecutará, en orden
  local id="" like="" x11=0 quitar deps src="$EA_DIR_TXT/src" cm
  if [[ -r "$OS_RELEASE" ]]; then
    id=$(sed -n 's/^ID=//p' "$OS_RELEASE" | tr -d "\"'"); like=$(sed -n 's/^ID_LIKE=//p' "$OS_RELEASE" | tr -d "\"'")
  fi
  [[ "${XDG_SESSION_TYPE:-}" == x11 ]] && x11=1
  quitar=$(efecto_paquetes | tr '\n' ' '); quitar=${quitar% }
  EA_CMDS=()
  case " $id $like " in
    *" neon "*|*" ubuntu "*|*" debian "*)
      [[ -n "$quitar" ]] && EA_CMDS+=("sudo apt remove -y $quitar")
      deps="git cmake g++ make extra-cmake-modules kwin-dev qt6-base-private-dev qt6-base-dev-tools libkf6kcmutils-dev libdrm-dev gettext"
      [[ $x11 -eq 1 ]] && deps+=" kwin-x11-dev"
      EA_CMDS+=("sudo apt install -y $deps") ;;
    *" fedora "*)
      [[ -n "$quitar" ]] && EA_CMDS+=("sudo rpm -e $quitar")     # exacto: falla si otro paquete lo necesita
      deps="git cmake gcc-c++ make extra-cmake-modules kwin-devel kf6-kconfigwidgets-devel libepoxy-devel kf6-kcmutils-devel kf6-ki18n-devel qt6-qtbase-private-devel wayland-devel libdrm-devel"
      [[ $x11 -eq 1 ]] && deps+=" kwin-x11-devel"
      EA_CMDS+=("sudo dnf install -y $deps") ;;
    *" arch "*)
      [[ -n "$quitar" ]] && EA_CMDS+=("sudo pacman -R --noconfirm $quitar")   # sin -c ni -s: solo esos, o nada
      deps="git cmake extra-cmake-modules base-devel vulkan-headers"
      [[ $x11 -eq 1 ]] && deps+=" kwin-x11"
      EA_CMDS+=("sudo pacman -S --needed --noconfirm $deps") ;;
    *) EA_TIPO=enlace; return 0 ;;
  esac
  [[ -d "$EA_DIR/src/.git" ]] || EA_CMDS+=("git clone -q $EA_REPO $src")
  cm="cmake -S $src -B $src/build -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_BUILD_TYPE=Release"
  [[ $x11 -eq 1 ]] && cm+=" -DKWIN_X11=ON"
  EA_CMDS+=("git -C $src checkout -q -f $EA_COMMIT" "git -C $src clean -q -f -d -x" "git -C $src apply $EA_DIR_TXT/minimo-animado.patch"
            "$cm" "cmake --build $src/build -j" "sudo cmake --install $src/build")
  EA_TIPO=sudo
  command -v sudo >/dev/null || EA_TIPO=sin-sudo
  return 0
}
kwin_version() {  # → versión de KWin de la sesión (vacía si no se sabe)
  local b=kwin_wayland
  [[ "${XDG_SESSION_TYPE:-}" == x11 ]] && b=kwin_x11
  command -v "$b" >/dev/null || return 0
  "$b" --version 2>/dev/null | awk 'NR == 1 { print $NF }'
}
efecto_dueno() {  # ruta → 0 si un paquete del sistema es dueño de ese archivo
  if command -v dpkg >/dev/null; then dpkg -S "$1" >/dev/null 2>&1
  elif command -v rpm >/dev/null; then rpm -qf "$1" >/dev/null 2>&1
  elif command -v pacman >/dev/null; then pacman -Qo "$1" >/dev/null 2>&1
  else return 1; fi
}
efecto_comprobar() {  # comando → 0 si es seguro ejecutarlo con sudo; si no, explica por qué y 1
  local cmd=$1 pk=() p sim fuera=() build stage f
  case "$cmd" in
    "sudo apt remove -y "*)        # apt puede arrastrar a otros paquetes: primero se simula
      read -ra pk <<<"${cmd#sudo apt remove -y }"
      if ! sim=$(LC_ALL=C apt-get -s remove "${pk[@]}" 2>/dev/null); then
        warn "No pude simular la desinstalación de ${pk[*]}; no se quita nada."; return 1
      fi
      while read -r p; do [[ " ${pk[*]} " == *" $p "* ]] || fuera+=("$p"); done < <(sed -n 's/^Remv \([^ ]*\).*/\1/p' <<<"$sim")
      if [[ ${#fuera[@]} -gt 0 ]]; then
        warn "Al quitar ${pk[*]}, apt también quitaría: ${fuera[*]}. No se quita nada; quítalo tú si estás de acuerdo."; return 1
      fi ;;
    "sudo apt install -y "*)       # instalar también puede quitar paquetes en conflicto: se simula
      read -ra pk <<<"${cmd#sudo apt install -y }"
      if ! sim=$(LC_ALL=C apt-get -s install "${pk[@]}" 2>/dev/null); then
        warn "No pude simular la instalación de las herramientas para compilar; no se instala nada."; return 1
      fi
      mapfile -t fuera < <(sed -n 's/^Remv \([^ ]*\).*/\1/p' <<<"$sim")
      if [[ ${#fuera[@]} -gt 0 ]]; then
        warn "Instalar las herramientas para compilar quitaría: ${fuera[*]}. No se instala nada."; return 1
      fi ;;
    "sudo cmake --install "*)      # antes de escribir en /usr: nada de lo que instala puede ser de otro paquete
      build=${cmd#sudo cmake --install }; build=${build/#\~/$HOME}
      stage="$EA_DIR/prueba-instalacion"; rm -rf -- "${stage:?}"
      if ! DESTDIR="$stage" cmake --install "$build" >/dev/null 2>&1; then
        rm -rf -- "${stage:?}"; warn "No pude preparar la lista de archivos a instalar; no se instala nada."; return 1
      fi
      while IFS= read -r -d '' f; do
        f=${f#"$stage"}
        [[ "$f" == /usr/* ]] || fuera+=("$f (fuera de /usr)")
        if [[ -e "$f" ]] && efecto_dueno "$f"; then fuera+=("$f"); fi
      done < <(find "$stage" \( -type f -o -type l \) -print0 2>/dev/null)
      rm -rf -- "${stage:?}"
      if [[ ${#fuera[@]} -gt 0 ]]; then
        warn "Instalar el efecto reemplazaría archivos de otro paquete: ${fuera[*]}. No se instala nada."; return 1
      fi ;;
  esac
  return 0
}
efecto_animado_instalar() {  # compila e instala la versión animada; nunca detiene a Minimo si algo falla
  local c
  EF_INTENTADO=1
  say "Compilando el efecto de los bordes con arcoíris y parpadeo"
  mkdir -p "$EA_DIR"
  payload minimo-animado.patch > "$EA_DIR/minimo-animado.patch"
  for c in "${EA_CMDS[@]}"; do
    if ! efecto_comprobar "$c"; then
      warn "Tu elección queda guardada; mientras tanto, el borde se ve fijo (si el efecto normal está instalado)."
      return 1
    fi
    printf '   %s$ %s%s\n' "$DIM" "$c" "$R"
    # los comandos los arma Minimo (sin nada que escriba el usuario); eval expande «~» y usa las mismas funciones
    if ! eval "$c"; then
      warn "No se pudo compilar o instalar el efecto (falló: $c)."
      warn "Tu elección queda guardada; mientras tanto, el borde se ve fijo (si el efecto normal está instalado)."
      return 1
    fi
  done
  mkdir -p "$CONF_DIR"
  printf 'KWIN=%s\nSESION=%s\nCOMMIT=%s\n' "$(kwin_version)" "${XDG_SESSION_TYPE:-}" "$EA_COMMIT" > "$EA_CONF"
  if efecto_animado; then EF_RECIEN=1; msg "   Efecto instalado."; return 0; fi
  warn "La compilación terminó, pero no encuentro el efecto; cierra sesión, vuelve a entrar y ejecuta Reconfigurar."
  return 1
}
efecto_animado_mostrar() {  # la lista de comandos, como se ejecutarán
  printf '      %s\n' "${EA_CMDS[@]}"
}
ofrecer_efecto_animado() {  # muestra lo que se ejecutará y pregunta [s/N]; 0 si se instaló
  local ok
  efecto_animado_plan
  echo
  case "$EA_TIPO" in
    sudo)
      printf "$(T '   Para el arcoíris y el parpadeo, Minimo compila su propia versión del efecto. Se ejecutará:\n')"
      efecto_animado_mostrar
      printf "$(T '\n   ¿Continuar? Te pedirá tu contraseña. [s/N] ')"
      read -r ok || ok=""
      if [[ "$ok" =~ ^[sSyY] ]]; then
        efecto_animado_instalar && return 0
      else
        msg "   De acuerdo, no se compila. Tu elección queda guardada; mientras tanto, el borde se ve fijo (si el efecto normal está instalado)."
      fi ;;
    sin-sudo)
      printf "$(T '   Para el arcoíris y el parpadeo, Minimo compila su propia versión del efecto. Hay que ejecutar:\n')"
      efecto_animado_mostrar
      msg "   (No encontré sudo: ejecuta como administrador los comandos con sudo.)" ;;
    *)
      printf "$(T '   El arcoíris y el parpadeo necesitan compilar el efecto; en tu distribución, sigue las instrucciones de:\n')"
      printf '      %s\n' "https://github.com/matinlotfali/KDE-Rounded-Corners"
      msg "   Tu elección queda guardada; mientras tanto, el borde se ve fijo (si el efecto normal está instalado)." ;;
  esac
  return 1
}
efecto_vigia() {  # true: al iniciar sesión, avisa si Plasma se actualizó y hay que volver a compilar el efecto
  local a="$HOME/.config/autostart/minimo-efecto-bordes.desktop" sh="$D/minimo/efecto-vigia.sh"
  if [[ "$1" == true ]]; then
    mkdir -p "$HOME/.config/autostart" "$D/minimo"
    write_file "$sh" efecto-vigia.sh; chmod +x "$sh"
    printf '[Desktop Entry]\nType=Application\nName=Minimo (bordes animados)\nExec=sh "%s"\nNoDisplay=true\nX-KDE-autostart-phase=2\nX-Minimo=1\n' \
      "$sh" > "$a"
  else
    rm -f "$a" "$sh"
  fi
  return 0
}
reconstruir_efecto() {  # --reconstruir-efecto: vuelve a compilar e instalar la versión animada (tras actualizar Plasma)
  local ok
  efecto_animado_plan
  case "$EA_TIPO" in
    sudo)
      if [[ $INTERACTIVE -eq 1 ]]; then
        printf "$(T '   Minimo volverá a compilar su versión del efecto de los bordes. Se ejecutará:\n')"
        efecto_animado_mostrar
        printf "$(T '\n   ¿Continuar? Te pedirá tu contraseña. [s/N] ')"
        read -r ok || ok=""
        [[ "$ok" =~ ^[sSyY] ]] || { msg "   De acuerdo, no se compila."; return 0; }
      elif [[ $YES -ne 1 ]]; then
        msg "   Sin pantalla: añade --si para compilar sin preguntar (sudo te pedirá la contraseña)."; return 0
      fi
      if efecto_animado_instalar; then
        bordes_recargar
        msg "   Listo. Cierra sesión y vuelve a entrar para que KWin cargue el efecto nuevo."
      fi ;;
    sin-sudo)
      printf "$(T '   No encontré sudo. Ejecuta como administrador:\n')"; efecto_animado_mostrar ;;
    *)
      printf "$(T '   En tu distribución, compila el efecto siguiendo las instrucciones de:\n')"
      printf '      %s\n' "https://github.com/matinlotfali/KDE-Rounded-Corners" ;;
  esac
  return 0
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
  if [[ -f "$EA_DIR/src/build/install_manifest.txt" ]]; then   # la versión que compiló Minimo
    # shellcheck disable=SC2088  # es el texto del comando que se muestra
    printf "$(T '  El efecto de los bordes que compiló Minimo sigue instalado (Minimo no lo quita). Para quitarlo: %s\n')" \
      'sudo xargs rm -f < ~/.cache/minimo/efecto-bordes/src/build/install_manifest.txt'
    return 0
  fi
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
    if ! efecto_comprobar "$c"; then    # apt install se simula: si quitaría algún paquete, no se sigue
      warn "Tu elección queda guardada: los bordes aparecerán al instalarlo y volver a entrar."
      return 1
    fi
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
  if bordes_animados; then                       # arcoíris o parpadeo: la versión que compila Minimo
    efecto_animado && return 0
    ofrecer_efecto_animado || true
    [[ -n "$EF_RECIEN" ]] && msg "   Los bordes se aplican al terminar; se verán del todo al cerrar sesión y volver a entrar."
    printf "$(T '   %sEnter para seguir%s ')" "$DIM" "$R"; read -r ok || true
    return 0
  fi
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

apply_bordes_animados() {  # arcoíris o parpadeo: necesitan la versión que compila Minimo
  if ! efecto_animado && [[ "$INSTALAR_EFECTO" -eq 1 && -z "$EF_INTENTADO" ]]; then   # sin menú, solo si lo pediste
    efecto_animado_plan
    if [[ "$EA_TIPO" == sudo ]]; then efecto_animado_instalar || true; fi
  fi
  if efecto_animado; then
    efecto_vigia true
    bordes_recargar
    [[ -n "$EF_RECIEN" ]] && msg "   El efecto se cargará del todo al cerrar sesión y volver a entrar."
  else
    efecto_vigia false
    efecto_bordes && bordes_recargar              # el efecto normal dibuja el borde fijo, del acento
    warn "El arcoíris y el parpadeo necesitan la versión del efecto que compila Minimo. Para instalarla:"
    printf '      %s\n' "bash minimo.sh --reconstruir-efecto"
    warn "Tu elección queda guardada; mientras tanto, el borde se ve fijo (si el efecto normal está instalado)."
  fi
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
    bordes_quitar; bordes_recargar; efecto_vigia false
    return 0
  fi
  say "Bordes de ventana · $(bordes_text)"
  local G=Round-Corners rgb pal=false custom=true
  rgb=$(borde_rgb)
  # el acento (también el automático) sigue a Plasma; el arcoíris usa el acento si el efecto no lo sabe dibujar
  if [[ "$S_BORDES" == acento || "$S_BORDES" == arcoiris ]]; then pal=true; custom=false; rgb=$ACC; fi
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
  # arcoíris y parpadeo (los lee solo la versión de Minimo); apagados, las claves vuelven a «no»
  if [[ "$S_BORDES" == arcoiris ]]; then
    kw kwinrc "$G" OutlineRainbow true; kw kwinrc "$G" OutlineRainbowPeriod "$(arcoiris_periodo)"
  else
    kw kwinrc "$G" OutlineRainbow false; kw kwinrc "$G" OutlineRainbowPeriod 0
  fi
  kw kwinrc "$G" OutlineRainbowSaturation 0.55
  kw kwinrc "$G" OutlinePulse "$([[ "$S_PARPADEO" == si ]] && echo true || echo false)"
  kw kwinrc "$G" OutlinePulsePeriod 4
  kw kwinrc "$G" OutlinePulseMin 0.35
  kw kwinrc "$G" AnimateInactiveOutline false     # solo la ventana activa se anima
  kw kwinrc Plugins "${FX_BORDES}Enabled" true
  if bordes_animados; then apply_bordes_animados; return 0; fi
  efecto_vigia false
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
