#@ lib/wizard.sh — Pantallas del asistente y resumen
# --- Pantallas de elección -----------------------------------------------------------
pick() {  # array tipo-muestra título subtítulo clave-actual → nueva clave en PICKED
  local arrname=$1 kind=$2 title=$3 sub=$4 cur=$5 i key nm desc def
  local -n arr=$arrname
  header
  printf '\n   %s%s%s\n' "$B" "$(T "$title")" "$R"
  [[ -n "$sub" ]] && printf '   %s%s%s\n' "$DIM" "$(T "$sub")" "$R"
  [[ -n "${PICK_NOTE:-}" ]] && printf '\n%s\n' "$PICK_NOTE"
  echo
  def=$(find_by_key "$arrname" "$cur"); def=${def:-0}
  for i in "${!arr[@]}"; do
    key=$(field "${arr[$i]}" 1); nm=$(T "$(field "${arr[$i]}" 2)")
    if [[ "$kind" == none ]]; then
      desc=$(T "$(field "${arr[$i]}" "$([[ $arrname == ANIMS ]] && echo 4 || echo 3)")")
      printf '    %2s   %s%s%s%s\n' "$((i+1))" "$(pad "$nm" 22)" "$DIM" "$desc" "$R"
    elif [[ "$key" == auto ]]; then
      printf '    %2s   %s%s%s  %s\n' "$((i+1))" "$(swatch_mini 214,168,92)" "$(swatch_mini 108,192,143)" "$(swatch_mini 111,163,224)" "$nm"
    else
      printf '    %2s   %s  %s\n' "$((i+1))" "$(swatch "$(swatch_for "$kind" "$key")")" "$nm"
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
step_carpetas()  { pick FOLDERS   carpetas "$1Color de las carpetas" "Iconos Papirus; solo cambia el color de las carpetas" "$S_CARPETAS"; S_CARPETAS=$PICKED; }
step_dolphin()   { pick DOLPHINS  none     "$1Explorador de archivos (Dolphin)" ""                                         "$S_DOLPHIN";  S_DOLPHIN=$PICKED; }
# shellcheck disable=SC2034  # se lee por referencia en pick() y find_by_key()
CATS=(
  "auto|Automático|blanco en modo oscuro, negro en modo claro (recomendado)"
  "blanco|Blanco|resalta sobre la barra oscura"
  "negro|Negro|resalta sobre la barra clara"
)
step_icono() {
  while true; do
    pick LAUNCHERS none "$1Ícono del menú de inicio" "" "$S_ICONO"; S_ICONO=$PICKED
    [[ $GO_BACK -eq 0 && "$S_ICONO" == gato ]] || return 0
    substep pick CATS none "$1Color del gato" "Toda la silueta en un solo color" "$S_GATO"; S_GATO=$PICKED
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
      if python3 "$TMPROOT/sounds.py" "$tmb" --uno "$TMPROOT/muestra-$tmb.wav" 2>/dev/null; then play_wav "$TMPROOT/muestra-$tmb.wav"; fi
      continue
    fi
    if [[ -z "$n" ]]; then S_SONIDOS=$(field "${SOUNDS[$def]}" 1); return 0; fi
    if [[ "$n" =~ ^[0-9]+$ ]] && (( n>=1 && n<=${#SOUNDS[@]} )); then S_SONIDOS=$(field "${SOUNDS[$((n-1))]}" 1); return 0; fi
  done
}
step_botones()   { pick BOTONES   none     "$1Botones de las ventanas" "Siempre arriba a la derecha"                     "$S_BOTONES";  S_BOTONES=$PICKED; }
step_barras()    { pick BARRAS    none     "$1Barras"               "Cómo se organizan la barra de tareas y el menú"  "$S_BARRA";    S_BARRA=$PICKED; }
step_buscador()  { pick BUSCADORES none    "$1Buscador (Alt+Espacio)" "La barra de búsqueda de Plasma"                 "$S_BUSCADOR"; S_BUSCADOR=$PICKED; }
step_entornos()  { pick ENTORNOS  none     "$1Entornos de escritorio" "Íconos en la barra para cambiar de entorno; con dos barras van arriba" "$S_ENTORNOS"; S_ENTORNOS=$PICKED; }
step_menu()      { pick MENUS     none     "$1Diseño del menú de inicio" "Lo que aparece al pulsar el ícono del menú"     "$S_MENU";     S_MENU=$PICKED; }
step_anim()      { pick ANIMS     none     "$1Animaciones"          ""                                                       "$S_ANIM";     S_ANIM=$PICKED; }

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

summary_lines() {  # imprime las 17 opciones (con número si $1 = 1)
  local n=${1:-0}
  sl() { if [[ $n -eq 1 ]]; then printf '   %2s   ' "$1"; else printf '     '; fi; }   # sl "" = línea extra sin número
  local lado=""
  if has_monitor; then
    if [[ "$UI" == es ]]; then lado=" · monitor a la $(name_of LADOS "$S_LADO" | tr '[:upper:]' '[:lower:]')"
    else lado=" · monitor on the $(name_of LADOS "$S_LADO" | tr '[:upper:]' '[:lower:]')"; fi
  fi
  if [[ "$S_TONO" == neutro ]]; then
    sl 1; printf '%s%s\n'     "$(pad "$(T "Modo")" 14)"        "$(mode_text)"
  else
    sl 1; printf '%s%s  %s\n' "$(pad "$(T "Modo")" 14)"        "$(swatch "$(swatch_for tono "$S_TONO")")" "$(mode_text)"
  fi
  if [[ "$S_ACENTO" == auto ]]; then
    sl 2; printf '%s%s%s%s  %s\n' "$(pad "$(T "Acento")" 14)" "$(swatch_mini 214,168,92)" "$(swatch_mini 108,192,143)" "$(swatch_mini 111,163,224)" "$(name_of ACCENTS "$S_ACENTO")"
  else
    sl 2; printf '%s%s  %s\n'   "$(pad "$(T "Acento")" 14)"      "$(swatch "$(swatch_for acento "$S_ACENTO")")" "$(name_of ACCENTS "$S_ACENTO")"
  fi
  sl 3; printf '%s%s  %s\n'   "$(pad "$(T "Fondo")" 14)"       "$(swatch "$(swatch_for fondo "$S_FONDO")")" "$(name_of WALLS "$S_FONDO")"
  sl 4; printf '%s%s  %s\n'   "$(pad "$(T "Carpetas")" 14)"    "$(swatch "$(swatch_for carpetas "$S_CARPETAS")")" "$(name_of FOLDERS "$S_CARPETAS")"
  sl 5; printf '%s%s\n'       "$(pad "$(T "Botones")" 14)"     "$(name_of BOTONES "$S_BOTONES")"
  sl 6; printf '%s%s\n'       "$(pad "$(T "Cursor")" 14)"      "$(name_of CURSORES "$S_CURSOR")"
  sl 7; printf '%s%s\n'       "$(pad "$(T "Dolphin")" 14)"     "$(name_of DOLPHINS "$S_DOLPHIN")"
  sl 8; printf '%s%s\n'       "$(pad "$(T "Barras")" 14)"      "$(name_of BARRAS "$S_BARRA")"
  sl 9; printf '%s%s\n'       "$(pad "$(T "Entornos")" 14)" "$(name_of ENTORNOS "$S_ENTORNOS")"
  sl 10; printf '%s%s%s\n'     "$(pad "$(T "Ícono menú")" 14)" "$(name_of LAUNCHERS "$S_ICONO")" "$([[ $S_ICONO == gato ]] && echo " · $(name_of CATS "$S_GATO" | tr '[:upper:]' '[:lower:]')")"
  sl 11; printf '%s%s\n'      "$(pad "$(T "Menú inicio")" 14)" "$(name_of MENUS "$S_MENU")"
  sl 12; printf '%s%s\n'      "$(pad "$(T "Buscador")" 14)"    "$(name_of BUSCADORES "$S_BUSCADOR")"
  sl 13; printf '%s%s\n'      "$(pad "$(T "Animaciones")" 14)" "$(name_of ANIMS "$S_ANIM")"
  sl 14; printf '%s%s%s\n'    "$(pad "$(T "Widgets")" 14)"     "$(widgets_text)" "$lado"
  if has_monitor && [[ -n "$S_ORDEN" ]]; then
    sl ""; printf '%s%s\n'    "$(pad "" 14)"                    "$(order_text)"
  fi
  sl 15; printf '%s%s\n'      "$(pad "$(T "Tipografía")" 14)"  "$(font_text)"
  sl 16; printf '%s%s\n'      "$(pad "$(T "Terminal")" 14)"    "$(terminal_text)"
  sl 17; printf '%s%s\n'      "$(pad "$(T "Sonidos")" 14)"     "$(name_of SOUNDS "$S_SONIDOS")"
  return 0
}

