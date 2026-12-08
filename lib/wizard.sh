#@ lib/wizard.sh — Pantallas del asistente y resumen
# --- Pantallas de elección -----------------------------------------------------------
pick_marca() {  # array clave actual descripción → « · recomendado» y, en Reconfigurar, «◂ actual»
  local rec=${RECOMENDADO[$1]:-} out=""
  [[ -n "$rec" && "$2" == "$rec" && "$4" != *recomendad* ]] && out+="$DIM · $(T "recomendado")$R"
  [[ ${#ORIG_VALS[@]} -gt 0 && "$2" == "$3" ]] && out+="  $B$(T "◂ actual")$R"
  printf '%s' "$out"
}
pick() {  # array tipo-muestra título subtítulo clave-actual → nueva clave en PICKED
  local arrname=$1 kind=$2 title=$3 sub=$4 cur=$5 i key nm desc def raw
  local -n arr=$arrname
  header
  printf '\n   %s%s%s\n' "$B" "$(T "$title")" "$R"
  [[ -n "$sub" ]] && printf '   %s%s%s\n' "$DIM" "$(T "$sub")" "$R"
  [[ -n "${PICK_NOTE:-}" ]] && printf '\n%s\n' "$PICK_NOTE"
  echo
  def=$(find_by_key "$arrname" "$cur"); def=${def:-0}
  for i in "${!arr[@]}"; do
    key=$(field "${arr[$i]}" 1); nm=$(T "$(field "${arr[$i]}" 2)")
    raw=$(field "${arr[$i]}" "$([[ $arrname == ANIMS ]] && echo 4 || echo 3)")
    if [[ "$kind" == none ]]; then
      desc=$(T "$raw")
      printf '    %2s   %s%s%s%s%s\n' "$((i+1))" "$(pad "$nm" 22)" "$DIM" "$desc" "$R" "$(pick_marca "$arrname" "$key" "$cur" "$raw")"
    elif [[ "$key" == auto ]]; then
      printf '    %2s   %s%s%s  %s%s\n' "$((i+1))" "$(swatch_mini 214,168,92)" "$(swatch_mini 108,192,143)" "$(swatch_mini 111,163,224)" "$nm" \
        "$(pick_marca "$arrname" "$key" "$cur" "$raw")"
    else
      printf '    %2s   %s  %s%s\n' "$((i+1))" "$(swatch "$(swatch_for "$kind" "$key")")" "$nm" "$(pick_marca "$arrname" "$key" "$cur" "$raw")"
    fi
  done
  i=$(ask_num "${#arr[@]}" "$def")
  if [[ $i -lt 0 ]]; then GO_BACK=1; PICKED=$cur; return 0; fi
  GO_BACK=0; PICKED=$(field "${arr[$i]}" 1)
}

substep() {  # paso dentro de otro: siempre se puede volver a la pantalla anterior del mismo paso
  local ab=$ALLOW_BACK; ALLOW_BACK=1; "$@"; ALLOW_BACK=$ab
}

step_cursor()    { pick CURSORES  none     "$1Cursor"               "La flecha del mouse y sus formas"               "$S_CURSOR";   S_CURSOR=$PICKED; }

step_modo() {
  while true; do
    pick MODES none "$1Modo" "Oscuro o claro; todo el tema se adapta" "$S_MODO"; S_MODO=$PICKED
    [[ $GO_BACK -eq 0 && -z "${F_TONO:-}" ]] || return 0
    substep step_tono "$1"
    [[ $GO_BACK -eq 1 ]] || return 0
  done
}
step_tono()      { pick TONOS     tono     "$1Tono del tema"        "Color de ventanas, barras y Konsole; las mismas paletas que los fondos" "$S_TONO"; S_TONO=$PICKED; }
mode_text() {  # «Oscuro» o «Oscuro · Azul»
  if [[ "$S_TONO" == neutro ]]; then name_of MODES "$S_MODO"; else printf '%s · %s' "$(name_of MODES "$S_MODO")" "$(name_of TONOS "$S_TONO")"; fi
}
step_acento()    { pick ACCENTS   acento   "$1Color de acento"      "Selecciones, hora del reloj, ícono del menú y detalles · «Automático» lo toma de tu fondo" "$S_ACENTO";   S_ACENTO=$PICKED; }
step_fondo()     { pick WALLS     fondo    "$1Fondo de pantalla"    "Montañas y lago minimalistas, en el tono que elijas"   "$S_FONDO";    S_FONDO=$PICKED; }
step_carpetas() {  # paso 4: el pack de íconos y, después, el color de sus carpetas
  while true; do
    pick ICON_PACKS none "$1Íconos y carpetas" "Primero el estilo de los íconos; después, el color de las carpetas" "$S_ICONOS"
    [[ $GO_BACK -eq 0 ]] || return 0
    S_ICONOS=$PICKED
    [[ "$S_ICONOS" != actual ]] || return 0
    substep step_carpeta_color "$1"
    [[ $GO_BACK -eq 1 ]] || return 0
  done
}
step_carpeta_color() {  # del acento · un color de la lista · el original del pack
  local modo cur sub
  case "$S_CARPETAS" in acento|original) modo=$S_CARPETAS ;; *) modo=color ;; esac
  sub=$(printf "$(T 'Las carpetas de %s')" "$(name_of ICON_PACKS "$S_ICONOS")")
  while true; do
    pick CARPETA_MODOS none "$1Color de las carpetas" "$sub" "$modo"
    [[ $GO_BACK -eq 0 ]] || return 0
    case "$PICKED" in acento|original) S_CARPETAS=$PICKED; return 0 ;; esac
    cur=$S_CARPETAS; [[ -n "$(find_by_key FOLDER_COLORES "$cur")" ]] || cur=$(field "${FOLDER_COLORES[0]}" 1)
    substep pick FOLDER_COLORES carpetas "$1Color de las carpetas" "$sub" "$cur"
    [[ $GO_BACK -eq 1 ]] || { S_CARPETAS=$PICKED; return 0; }
    modo=color
  done
}
carpetas_text() {  # «Colloid · carpetas del acento», «Papirus · carpetas: Azul»…
  local p; p=$(name_of ICON_PACKS "$S_ICONOS")
  case "$S_ICONOS:$S_CARPETAS" in
    actual:*)   printf '%s' "$p" ;;
    *:acento)   printf '%s · %s' "$p" "$(T "carpetas del acento")" ;;
    *:original) printf '%s · %s' "$p" "$(T "carpetas originales")" ;;
    *)          printf '%s · %s %s' "$p" "$(T "carpetas:")" "$(name_of FOLDERS "$S_CARPETAS")" ;;
  esac
}
step_dolphin()   { pick DOLPHINS  none     "$1Explorador de archivos (Dolphin)" "Cómo se ve la ventana de tus archivos"                                         "$S_DOLPHIN";  S_DOLPHIN=$PICKED; }
# shellcheck disable=SC2034  # se lee por referencia en pick() y find_by_key()
CATS=(
  "auto|Automático|blanco en modo oscuro, negro en modo claro (recomendado)"
  "blanco|Blanco|resalta sobre la barra oscura"
  "negro|Negro|resalta sobre la barra clara"
)
icono_con_color() { [[ "$S_ICONO" == gato || " $SILUETAS " == *" $S_ICONO "* ]]; }   # el gato y las siluetas: blanco o negro
step_icono() {
  while true; do
    pick LAUNCHERS none "$1Ícono del menú de inicio" "El botón de la barra que abre el menú de aplicaciones" "$S_ICONO"; S_ICONO=$PICKED
    [[ $GO_BACK -eq 0 ]] && icono_con_color || return 0
    if [[ "$S_ICONO" == gato ]]; then substep pick CATS none "$1Color del gato" "Toda la silueta en un solo color" "$S_GATO"
    else substep pick CATS none "$1Color del ícono" "Toda la silueta en un solo color" "$S_GATO"; fi
    S_GATO=$PICKED
    [[ $GO_BACK -eq 1 ]] || return 0
  done
}
play_wav() {
  local p
  for p in pw-play paplay aplay; do
    if command -v "$p" >/dev/null; then ("$p" "$1" >/dev/null 2>&1 9>&- &); return 0; fi
  done
  printf "$(T '   %sNo encontré un reproductor de audio (pw-play, paplay o aplay).%s\n')" "$DIM" "$R" >&2
  sleep 1; return 0
}
step_sonidos() {
  local n i def
  if ! command -v python3 >/dev/null; then
    header; printf "$(T '\n   %s%sSonidos%s\n\n   Para crear los sonidos Minimo hace falta python3.\n')" "$B" "$1" "$R"
    printf "$(T '   Se usarán los sonidos de KDE.\n')"; S_SONIDOS=kde; sleep 2; return 0
  fi
  while true; do
    header
    printf "$(T '\n   %s%sSonidos del sistema%s\n')" "$B" "$1" "$R"
    printf "$(T '   %sNotificaciones, inicio de sesión, conectar USB, errores…%s\n\n')" "$DIM" "$R"
    for i in "${!SOUNDS[@]}"; do
      printf '    %2s   %s%s%s%s\n' "$((i+1))" "$(pad "$(T "$(field "${SOUNDS[$i]}" 2)")" 12)" "$DIM" "$(T "$(field "${SOUNDS[$i]}" 3)")" "$R"
    done
    def=$(find_by_key SOUNDS "$S_SONIDOS"); def=${def:-0}
    printf "$(T '\n   %sEscribe e y el número para escuchar una muestra (ej: e1)%s')" "$DIM" "$R"
    printf "$(T '\n   %sElige 1-%s%s (Enter = %s): ')" "$DIM" "${#SOUNDS[@]}$(back_hint)" "$R" "$((def+1))"
    read -r n || n=""
    if [[ "$n" == 0 && $ALLOW_BACK -eq 1 ]]; then GO_BACK=1; return 0; fi
    GO_BACK=0
    if [[ "$n" =~ ^[eE]([0-9]+)$ ]] && (( BASH_REMATCH[1] >= 1 && BASH_REMATCH[1] <= ${#SOUNDS[@]} )) \
       && [[ "$(field "${SOUNDS[$((BASH_REMATCH[1]-1))]}" 1)" != kde ]]; then
      local tmb; tmb=$(field "${SOUNDS[$((BASH_REMATCH[1]-1))]}" 1)
      payload sounds.py > "$TMPROOT/sounds.py"
      if python3 -I "$TMPROOT/sounds.py" "$tmb" --uno "$TMPROOT/muestra-$tmb.wav" 2>/dev/null; then play_wav "$TMPROOT/muestra-$tmb.wav"; fi
      continue
    fi
    if [[ -z "$n" ]]; then S_SONIDOS=$(field "${SOUNDS[$def]}" 1); return 0; fi
    if [[ "$n" =~ ^[0-9]+$ ]] && (( n>=1 && n<=${#SOUNDS[@]} )); then S_SONIDOS=$(field "${SOUNDS[$((n-1))]}" 1); return 0; fi
  done
}
botones_arr() {  # con un tema descargado, la primera opción son los botones de ese tema
  if [[ "$S_TEMA" == minimo ]]; then echo BOTONES; else echo BOTONES_TEMA; fi
}
step_botones()   { pick "$(botones_arr)" none "$1Botones de las ventanas" "Siempre arriba a la derecha"                 "$S_BOTONES";  S_BOTONES=$PICKED; }
step_tema()      { pick TEMAS     none     "$1Tema del escritorio"  "Barra, menús y ventanas; los colores, iconos y fondo siguen siendo los de Minimo" "$S_TEMA"; S_TEMA=$PICKED; }

bordes_nota() {  # aviso en el paso de bordes si falta el efecto de KWin que los dibuja
  efecto_bordes && return 0
  printf '   %s%s%s' "$DIM" "$(T "Necesitan el efecto «Rounded Corners» de KWin (no está instalado). Puedes elegirlos igual: Minimo te ofrecerá instalarlo.")" "$R"
}
step_bordes() {  # no · según el tema · acento · un color · arcoíris; después, movimiento y animación
  while true; do
    PICK_NOTE=$(bordes_nota)
    pick BORDES none "$1Bordes de ventana" "¿Bordes de color en las ventanas? Una línea fina, sin brillo" "$(borde_tipo)"
    PICK_NOTE=""
    [[ $GO_BACK -eq 0 ]] || return 0
    if [[ "$PICKED" == color ]]; then
      substep step_borde_color "$1"
      [[ $GO_BACK -eq 0 ]] || continue
    else
      S_BORDES=$PICKED
    fi
    [[ "$S_BORDES" != no ]] || return 0
    if [[ "$S_BORDES" == arcoiris ]]; then
      substep step_arcoiris "$1"
      [[ $GO_BACK -eq 0 ]] || continue
    fi
    substep step_parpadeo "$1"
    [[ $GO_BACK -eq 0 ]] || continue
    ofrecer_efecto; return 0
  done
}
step_arcoiris() { pick ARCOIRIS  none "$1Movimiento del arcoíris" "Los colores pueden quedarse quietos o girar alrededor de la ventana activa" "$S_ARCOIRIS"; [[ $GO_BACK -eq 0 ]] && S_ARCOIRIS=$PICKED; return 0; }
step_parpadeo() { pick PARPADEOS none "$1Animación del borde" "Solo en la ventana activa; las demás quedan quietas" "$S_PARPADEO"; [[ $GO_BACK -eq 0 ]] && S_PARPADEO=$PICKED; return 0; }
step_borde_color() {
  local cur=$S_BORDES hex
  [[ "$cur" == \#* ]] && cur=personalizado
  [[ -n "$(find_by_key BORDE_COLORES "$cur")" ]] || cur=$(field "${BORDE_COLORES[0]}" 1)
  while true; do
    pick BORDE_COLORES borde "$1Color del borde" "Más intenso en la ventana activa, suave en las demás" "$cur"
    [[ $GO_BACK -eq 0 ]] || return 0
    if [[ "$PICKED" != personalizado ]]; then S_BORDES=$PICKED; return 0; fi
    while true; do
      printf "$(T '\n   %sEscribe el color, por ejemplo #5e81ac · 0 = volver:%s ')" "$DIM" "$R" >&2
      read -r hex || hex=0
      hex=$(tr '[:upper:]' '[:lower:]' <<<"$hex"); [[ -z "$hex" || "$hex" == \#* ]] || hex="#$hex"
      if [[ -z "$hex" || "$hex" == "#0" ]]; then break; fi
      if [[ "$hex" =~ ^#[0-9a-f]{6}$ ]]; then S_BORDES=$hex; GO_BACK=0; return 0; fi
      printf "$(T '   %sColor no válido: usa seis cifras hexadecimales, como #5e81ac%s\n')" "$DIM" "$R" >&2
    done
    cur=personalizado
  done
}
step_barras()    { pick BARRAS    none     "$1Barras"               "Cómo se organizan la barra de tareas y el menú"  "$S_BARRA";    S_BARRA=$PICKED; }
step_buscador()  { pick BUSCADORES none    "$1Buscador (Alt+Espacio)" "La barra de búsqueda de Plasma"                 "$S_BUSCADOR"; S_BUSCADOR=$PICKED; }
step_entornos()  { pick ENTORNOS  none     "$1Entornos de escritorio" "Íconos en la barra para cambiar de entorno; con dos barras van arriba" "$S_ENTORNOS"; S_ENTORNOS=$PICKED; }
step_menu()      { pick MENUS     none     "$1Diseño del menú de inicio" "Lo que aparece al pulsar el ícono del menú"     "$S_MENU";     S_MENU=$PICKED; }
step_anim()      { pick ANIMS     none     "$1Animaciones"          "Cómo se abren, cierran y mueven las ventanas y los menús"                                                       "$S_ANIM";     S_ANIM=$PICKED; }

has_w() { [[ ",$S_WIDGETS," == *",$1,"* ]]; }
has_monitor() { has_w cpu || has_w ram || has_w gpu || has_w disco || has_w procesos || has_w encendido; }
widgets_text() {
  if [[ "$S_WIDGETS" == ninguno || -z "$S_WIDGETS" ]]; then msg "Ninguno"; return 0; fi
  local out="" i k
  for i in "${!WIDGETS[@]}"; do
    k=$(field "${WIDGETS[$i]}" 1)
    if has_w "$k"; then out+="${out:+, }$(T "$(field "${WIDGETS[$i]}" 2)")"; fi
  done
  echo "$out"
}
step_widgets() {
  local line n i k sel=() stage=lista
  for i in "${!WIDGETS[@]}"; do
    k=$(field "${WIDGETS[$i]}" 1); if has_w "$k"; then sel[i]=1; else sel[i]=0; fi
  done
  while true; do
    case "$stage" in
      lista)
        header
        printf "$(T '\n   %s%sWidgets del escritorio%s\n')" "$B" "$1" "$R"
        printf "$(T '   %sMarca los que quieras; puedes elegir varios%s\n\n')" "$DIM" "$R"
        for i in "${!WIDGETS[@]}"; do
          if [[ ${sel[$i]} -eq 1 ]]; then
            printf '    %2s   %s●%s  %s\n' "$((i+1))" "$(fgc "$(swatch_for acento "$S_ACENTO")")" "$R" "$(T "$(field "${WIDGETS[$i]}" 2)")"
          else
            printf '    %2s   %s○  %s%s\n' "$((i+1))" "$DIM" "$(T "$(field "${WIDGETS[$i]}" 2)")" "$R"
          fi
        done
        printf "$(T '\n   %sEscribe números para marcar o desmarcar (ej: 2 3 5)%s\n')" "$DIM" "$R"
        printf "$(T '   %sEnter para continuar%s:%s ')" "$DIM" "$(back_hint)" "$R"
        read -r line || line=""
        if [[ "$line" == 0 && $ALLOW_BACK -eq 1 ]]; then GO_BACK=1; return 0; fi
        if [[ -n "$line" ]]; then
          for n in ${line//,/ }; do
            if [[ "$n" =~ ^[0-9]+$ ]] && (( n>=1 && n<=${#WIDGETS[@]} )); then
              sel[n-1]=$(( 1 - ${sel[n-1]} ))
            fi
          done
          continue
        fi
        S_WIDGETS=""
        for i in "${!WIDGETS[@]}"; do
          if [[ ${sel[$i]} -eq 1 ]]; then S_WIDGETS+="${S_WIDGETS:+,}$(field "${WIDGETS[$i]}" 1)"; fi
        done
        [[ -n "$S_WIDGETS" ]] || S_WIDGETS=ninguno
        has_monitor || { GO_BACK=0; return 0; }
        stage=lado ;;
      lado)
        substep pick LADOS none "$1Lado del monitor" "Siempre debajo de la fecha y hora" "$S_LADO"; S_LADO=$PICKED
        if [[ $GO_BACK -eq 1 ]]; then stage=lista; else stage=orden; fi ;;
      orden)
        substep step_orden "$1"
        if [[ $GO_BACK -eq 1 ]]; then stage=lado; else return 0; fi ;;
    esac
  done
}

# Orden del monitor: «predeterminado» o una lista propia. S_ORDEN vacío = predeterminado.
MONITOR_KEYS=(cpu ram gpu disco encendido procesos)
monitor_order() {  # orden actual completo (S_ORDEN y luego los que falten, en el orden predeterminado)
  local keys=() k
  for k in ${S_ORDEN//,/ }; do
    [[ " ${MONITOR_KEYS[*]} " == *" $k "* && " ${keys[*]} " != *" $k "* ]] && keys+=("$k")
  done
  for k in "${MONITOR_KEYS[@]}"; do [[ " ${keys[*]} " == *" $k "* ]] || keys+=("$k"); done
  echo "${keys[*]}"
}
widget_name() { T "$(field "$(row_of WIDGETS "$1")" 2)"; }
order_text() {  # «CPU › Memoria RAM › …» solo con los widgets elegidos
  local k txt=""
  for k in $(monitor_order); do has_w "$k" && txt+="${txt:+ › }$(widget_name "$k")"; done
  echo "$txt"
}
step_orden() {
  local line n i k cur=() rest=() picked=() def=predeterminado
  [[ -n "$S_ORDEN" ]] && def=personalizado
  while true; do
    pick ORDENES none "$1Orden del monitor" "Cómo se apilan los widgets debajo de la fecha y hora" "$def"
    [[ $GO_BACK -eq 1 ]] && return 0
    if [[ "$PICKED" == predeterminado ]]; then S_ORDEN=""; return 0; fi
    cur=(); for k in $(monitor_order); do has_w "$k" && cur+=("$k"); done
    while true; do
      header
      printf "$(T '\n   %s%sOrden personalizado%s\n')" "$B" "$1" "$R"
      printf "$(T '   %sDe arriba hacia abajo, debajo de la fecha y hora%s\n\n')" "$DIM" "$R"
      for i in "${!cur[@]}"; do printf '    %2s   %s\n' "$((i+1))" "$(widget_name "${cur[$i]}")"; done
      printf "$(T '\n   %sEscribe los números en el orden que quieras (ej: 3 1 2)%s\n')" "$DIM" "$R"
      printf "$(T '   %sEnter para dejarlo así%s:%s ')" "$DIM" "$(back_hint)" "$R"
      read -r line || line=""
      if [[ "$line" == 0 && $ALLOW_BACK -eq 1 ]]; then GO_BACK=1; break; fi
      if [[ -z "$line" ]]; then
        rest=(); for k in "${MONITOR_KEYS[@]}"; do [[ " ${cur[*]} " == *" $k "* ]] || rest+=("$k"); done
        S_ORDEN=$(IFS=,; echo "${cur[*]} ${rest[*]}" | tr ' ' ','); S_ORDEN=${S_ORDEN%,}
        GO_BACK=0; return 0
      fi
      picked=()
      for n in ${line//,/ }; do
        if [[ "$n" =~ ^[0-9]+$ ]] && (( n>=1 && n<=${#cur[@]} )) && [[ " ${picked[*]} " != *" ${cur[n-1]} "* ]]; then
          picked+=("${cur[n-1]}")
        fi
      done
      for k in "${cur[@]}"; do [[ " ${picked[*]} " == *" $k "* ]] || picked+=("$k"); done
      cur=("${picked[@]}")
    done
    GO_BACK=0   # volver desde la lista: de nuevo a «predeterminado o personalizado»
  done
}

step_fuente()     { pick_font FUENTES_VER escritorio "$1Tipografía del escritorio" "Menús, ventanas y barras" "$S_FUENTE"; S_FUENTE=$PICKED; }
font_text() { name_of FUENTES "$S_FUENTE"; }

prompt_preview() {  # cómo se verá el prompt Minimo, con tu usuario, tu equipo y tu color
  local h=${HOSTNAME:-$(uname -n)} sig='>'
  [[ "${LC_ALL:-${LC_CTYPE:-${LANG:-}}}" =~ [Uu][Tt][Ff]-?8 ]] && sig=$'\u276f'
  printf '      %s%s%s%s@%s%s  ~/%s\n      %s%s%s ls\n' "$(fgc "$ACC")" "$(id -un)" "$R" "$DIM" "${h%%.*}" "$R" "$(T "Documentos")" \
    "$(fgc "$ACC")" "$sig" "$R"
}
step_terminal() {  # tipografía, prompt y resumen; 0 vuelve a la pantalla anterior dentro del paso
  local s=0
  resolve >/dev/null 2>&1 || true   # para mostrar la muestra con tu color de acento
  while true; do
    case $s in
      0) pick_font TERMFONTS_VER terminal "$1Tipografía de la terminal" "Solo para Konsole" "$S_FUENTE_TERM"; S_FUENTE_TERM=$PICKED ;;
      1) PICK_NOTE=$(prompt_preview)
         substep pick PROMPTS none "$1Prompt de la terminal" "La línea donde escribes; así se ve el de Minimo:" "$S_PROMPT"; S_PROMPT=$PICKED
         PICK_NOTE="" ;;
      2) substep pick RESUMENES none "$1Resumen al abrir Konsole" "Como fastfetch, con los colores de tu tema; si no lo tienes, se descarga (sin contraseña)" "$S_RESUMEN"; S_RESUMEN=$PICKED ;;
    esac
    if [[ $GO_BACK -eq 1 ]]; then
      [[ $s -eq 0 ]] && return 0
      s=$((s - 1))
    else
      [[ $s -eq 2 ]] && return 0
      s=$((s + 1))
    fi
  done
}
terminal_text() {
  printf '%s · %s · %s' "$(name_of TERMFONTS "$S_FUENTE_TERM")" "$(if [[ $S_PROMPT == minimo ]]; then echo "prompt Minimo"; else T "prompt actual"; fi)" \
    "$(if [[ $S_RESUMEN == si ]]; then T "con resumen"; else T "sin resumen"; fi)"
}

# --- Resumen: las mismas secciones que el asistente y Reconfigurar --------------------------
summary_val() {  # número de opción → cómo se ve su valor ahora (con su muestra de color)
  case $1 in
    1)  if [[ "$S_TONO" == neutro ]]; then mode_text; else printf '%s  %s' "$(swatch "$(swatch_for tono "$S_TONO")")" "$(mode_text)"; fi ;;
    2)  if [[ "$S_ACENTO" == auto ]]; then
          printf '%s%s%s  %s' "$(swatch_mini 214,168,92)" "$(swatch_mini 108,192,143)" "$(swatch_mini 111,163,224)" "$(name_of ACCENTS "$S_ACENTO")"
        else printf '%s  %s' "$(swatch "$(swatch_for acento "$S_ACENTO")")" "$(name_of ACCENTS "$S_ACENTO")"; fi ;;
    3)  printf '%s  %s' "$(swatch "$(swatch_for fondo "$S_FONDO")")" "$(name_of WALLS "$S_FONDO")" ;;
    4)  if [[ "$S_ICONOS" == actual || "$S_CARPETAS" == original ]]; then carpetas_text
        else printf '%s  %s' "$(swatch "$(swatch_for carpetas "$S_CARPETAS")")" "$(carpetas_text)"; fi ;;
    5)  name_of TEMAS "$S_TEMA" ;;
    6)  name_of "$(botones_arr)" "$S_BOTONES" ;;
    7)  bordes_text ;;
    8)  name_of CURSORES "$S_CURSOR" ;;
    9)  name_of DOLPHINS "$S_DOLPHIN" ;;
    10) name_of BARRAS "$S_BARRA" ;;
    11) name_of ENTORNOS "$S_ENTORNOS" ;;
    12) printf '%s%s' "$(name_of LAUNCHERS "$S_ICONO")" "$(icono_con_color && echo " · $(name_of CATS "$S_GATO" | tr '[:upper:]' '[:lower:]')")" ;;
    13) name_of MENUS "$S_MENU" ;;
    14) name_of BUSCADORES "$S_BUSCADOR" ;;
    15) name_of ANIMS "$S_ANIM" ;;
    16) local lado=""
        if has_monitor; then
          if [[ "$UI" == es ]]; then lado=" · monitor a la $(name_of LADOS "$S_LADO" | tr '[:upper:]' '[:lower:]')"
          else lado=" · monitor on the $(name_of LADOS "$S_LADO" | tr '[:upper:]' '[:lower:]')"; fi
        fi
        printf '%s%s' "$(widgets_text)" "$lado" ;;
    17) font_text ;;
    18) terminal_text ;;
    19) name_of SOUNDS "$S_SONIDOS" ;;
  esac
}
SUMMARY_LABELS=("" "Modo y tono" "Color de acento" "Fondo de pantalla" "Íconos y carpetas" "Tema del escritorio"
  "Botones de ventana" "Bordes de ventana" "Cursor" "Dolphin" "Barras" "Entornos de escritorio" "Ícono del menú"
  "Menú de inicio" "Buscador" "Animaciones" "Widgets" "Tipografía" "Terminal" "Sonidos")

summary_lines() {  # las 19 opciones por secciones (con número si $1 = 1; en Reconfigurar, «• cambiado»)
  local n=${1:-0} i
  for (( i = 1; i < ${#SUMMARY_LABELS[@]}; i++ )); do
    if seccion_empieza "$i"; then
      (( i > 1 )) && echo
      printf '   %s%s%s\n' "$B" "$(seccion_de "$i")" "$R"
    fi
    if [[ $n -eq 1 ]]; then printf '   %3s  ' "$i"; else printf '     '; fi
    printf '%s%s' "$(lead "$(T "${SUMMARY_LABELS[$i]}")" 26)" "$(summary_val "$i")"
    cambiado "$i" && printf '  %s• %s%s' "$B" "$(T "cambiado")" "$R"
    echo
    if [[ $i -eq 16 ]] && has_monitor && [[ -n "$S_ORDEN" ]]; then   # orden propio del monitor, debajo
      if [[ $n -eq 1 ]]; then printf '        '; else printf '     '; fi
      printf '%s%s%s%s\n' "$(pad "" 26)" "$DIM" "$(order_text)" "$R"
    fi
  done
  return 0
}
