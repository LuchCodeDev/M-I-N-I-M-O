#@ lib/flows.sh — Flujos: instalar, reconfigurar y menú principal
# =========================================================================================
#  Flujos
# =========================================================================================
# Pasos del asistente, en orden, con la marca que los salta si llegaron por la línea de comandos
STEPS=(modo:F_MODO acento:F_ACENTO fondo:F_FONDO carpetas:F_CARPETAS tema:F_TEMA botones:F_BOTONES bordes:F_BORDES
       cursor:F_CURSOR dolphin:F_DOLPHIN
       barras:F_BARRA entornos:F_ENTORNOS icono:F_ICONO menu:F_MENU buscador:F_BUSCADOR anim:F_ANIM
       widgets:F_WIDGETS fuente:F_FUENTE terminal:F_TERMINAL sonidos:F_SONIDOS)
# Secciones (número del último paso de cada una): el asistente, el resumen y Reconfigurar las comparten
SECCIONES=("5|Apariencia" "9|Ventanas" "16|Escritorio" "19|Sistema")
seccion_de() {  # número de paso → nombre de su sección
  local s; for s in "${SECCIONES[@]}"; do (( $1 <= ${s%%|*} )) && { T "${s#*|}"; return 0; }; done
}
seccion_empieza() {  # 0 si el paso es el primero de su sección
  local s; [[ $1 -eq 1 ]] && return 0
  for s in "${SECCIONES[@]}"; do [[ $(( ${s%%|*} + 1 )) -eq $1 ]] && return 0; done
  return 1
}
# Lo que guarda cada opción (para marcar «cambiado» en Reconfigurar), en el orden de STEPS
ITEM_VARS=("" "S_MODO S_TONO" S_ACENTO S_FONDO "S_ICONOS S_CARPETAS" S_TEMA S_BOTONES "S_BORDES S_ARCOIRIS S_PARPADEO" S_CURSOR S_DOLPHIN S_BARRA
           S_ENTORNOS "S_ICONO S_GATO" S_MENU S_BUSCADOR S_ANIM "S_WIDGETS S_LADO S_ORDEN" S_FUENTE
           "S_FUENTE_TERM S_PROMPT S_RESUMEN" S_SONIDOS)
ORIG_VALS=()   # valores al entrar en Reconfigurar (vacío fuera de Reconfigurar)
item_val() { local v o=""; for v in ${ITEM_VARS[$1]}; do o+="${!v:-}|"; done; printf '%s' "$o"; }
cambiado() { [[ ${#ORIG_VALS[@]} -gt 0 && "$(item_val "$1")" != "${ORIG_VALS[$1]:-}" ]]; }
cuantos_cambios() { local i c=0; for (( i = 1; i < ${#ITEM_VARS[@]}; i++ )); do cambiado "$i" && c=$((c+1)); done; echo "$c"; }
wizard_steps() {  # [desde-el-final] recorre los pasos; con 0 se vuelve al anterior sin perder lo elegido
  local n=${#STEPS[@]} i=0 dir=1 first=-1 last=-1 step flag
  for i in "${!STEPS[@]}"; do
    flag=${STEPS[$i]#*:}; [[ -n "${!flag:-}" ]] && continue
    [[ $first -ge 0 ]] || first=$i
    last=$i
  done
  [[ $first -ge 0 ]] || return 0
  i=$first; [[ "${1:-}" == fin ]] && i=$last
  while (( i < n )); do
    step=${STEPS[$i]%%:*}; flag=${STEPS[$i]#*:}
    if [[ -n "${!flag:-}" ]]; then
      i=$((i + dir)); (( i < first )) && { i=$first; dir=1; }
      continue
    fi
    ALLOW_BACK=0; (( i > first )) && ALLOW_BACK=1
    GO_BACK=0
    STEP_INFO=$(printf "$(T 'Paso %s de %s · %s')" "$((i+1))" "$n" "$(seccion_de "$((i+1))")")
    "step_$step" ""
    if [[ $GO_BACK -eq 1 ]]; then dir=-1; else dir=1; fi
    i=$((i + dir)); (( i < first )) && { i=$first; dir=1; }
  done
  ALLOW_BACK=0; GO_BACK=0; STEP_INFO=""
}

flow_install() {
  if [[ $INTERACTIVE -eq 1 ]]; then
    local desde="" ok
    while true; do
      wizard_steps $desde
      header
      printf "$(T '\n   %sResumen%s\n\n')" "$B" "$R"
      summary_lines 0
      resolve
      if [[ "$AUTO" == true ]]; then
        printf "$(T '\n     %sEl color de acento cambiará solo, según tu fondo de pantalla.%s\n')" "$DIM" "$R"
      else
        printf "$(T '\n     %s—  15:13  —%s   %sasí se verá la hora del escritorio%s\n')" "$(fgc "$ACC")" "$R" "$DIM" "$R"
      fi
      [[ "${YES:-0}" -ne 1 ]] || break
      printf "$(T '\n   %sSe reemplazarán tus barras y el fondo de pantalla.%s\n')" "$DIM" "$R"
      printf "$(T '   %s0 = volver a los pasos para cambiar algo%s\n')" "$DIM" "$R"
      printf "$(T '   ¿Instalar ahora? [S/n] ')"
      read -r ok || ok=""
      if [[ "$ok" == 0 ]]; then desde=fin; continue; fi
      if [[ "$ok" =~ ^[nN] ]]; then msg "   Cancelado. No se cambió nada."; return 0; fi
      break
    done
  fi
  FONDO_ELEGIDO=1
  apply_all install
}

flow_reconfig() {
  if [[ ! -f "$STATE" ]]; then
    msg "  Minimo aún no está instalado; primero elige «Instalar»."; return 0
  fi
  if [[ $INTERACTIVE -eq 0 ]]; then apply_all reconfig; return 0; fi
  local n i c ok fin=0
  ORIG_VALS=(); for (( i = 1; i < ${#ITEM_VARS[@]}; i++ )); do ORIG_VALS[i]=$(item_val "$i"); done
  while true; do
    STEP_INFO=""; header
    printf "$(T '\n   %sReconfigurar%s  %s— elige qué quieres cambiar%s\n\n')" "$B" "$R" "$DIM" "$R"
    summary_lines 1
    c=$(cuantos_cambios)
    if [[ $c -eq 0 ]]; then
      printf "$(T '\n     A   %sAplicar%s       %ssin cambios todavía: vuelve a aplicar todo%s\n')" "$B" "$R" "$DIM" "$R"
    elif [[ $c -eq 1 ]]; then
      printf "$(T '\n     A   %sAplicar%s       %s1 cambio%s\n')" "$B" "$R" "$DIM" "$R"
    else
      printf "$(T '\n     A   %sAplicar%s       %s%s cambios%s\n')" "$B" "$R" "$DIM" "$c" "$R"
    fi
    printf "$(T '     0   Salir sin aplicar\n')"
    printf "$(T '\n   %sEscribe el número de lo que quieres cambiar (1-%s), A o 0:%s ')" "$DIM" "$((${#ITEM_VARS[@]} - 1))" "$R"
    read -r n || { n=0; fin=1; }
    case "$n" in
      a|A) ORIG_VALS=(); STEP_INFO=""; apply_all reconfig; return 0 ;;
      0|"")
        if [[ $c -gt 0 && $fin -eq 0 ]]; then
          printf "$(T '   ¿Salir sin aplicar %s cambio(s)? [s/N] ')" "$c"
          read -r ok || ok=s
          [[ "$ok" =~ ^[sSyY] ]] || continue
        fi
        ORIG_VALS=(); msg "   Sin cambios."; return 0 ;;
      *)
        if [[ "$n" =~ ^[0-9]+$ ]] && (( n >= 1 && n < ${#ITEM_VARS[@]} )); then
          ALLOW_BACK=1   # dentro de cada opción, 0 vuelve a esta lista sin cambiarla
          STEP_INFO="$(T "Reconfigurar") · $(seccion_de "$n")"
          "step_${STEPS[n-1]%%:*}" ""
          [[ $n -eq 3 && $GO_BACK -eq 0 ]] && FONDO_ELEGIDO=1
          ALLOW_BACK=0; STEP_INFO=""
        fi ;;
    esac
  done
}

main_menu() {
  local n has_state=0 has_backup=0
  [[ -f "$STATE" ]] && has_state=1
  [[ -d "$BACKUP_DIR" ]] && has_backup=1
  header
  printf "$(T '\n   %s¿Qué quieres hacer?%s\n\n')" "$B" "$R"
  printf "$(T '     1   Instalar Minimo            %sdesde cero, con todas las opciones%s\n')" "$DIM" "$R"
  if [[ $has_state -eq 1 ]]; then
    printf "$(T '     2   Reconfigurar               %scambiar color, fondo, Dolphin…%s\n')" "$DIM" "$R"
  else
    printf "$(T '     %s2   Reconfigurar               (primero instala Minimo)%s\n')" "$DIM" "$R"
  fi
  if [[ $has_backup -eq 1 ]]; then
    printf "$(T '     3   Volver a como estaba       %stu configuración de antes de Minimo%s\n')" "$DIM" "$R"
  else
    printf "$(T '     %s3   Volver a como estaba       (no hay copia todavía)%s\n')" "$DIM" "$R"
  fi
  printf "$(T '     4   Restablecer de fábrica     %sKDE Plasma como recién instalado%s\n')" "$DIM" "$R"
  printf "$(T '     0   Salir\n')"
  printf "$(T '\n   %sElige 1-4 o 0:%s ')" "$DIM" "$R"
  read -r n || n=0
  case "$n" in
    1) flow_install ;;
    2) flow_reconfig ;;
    3) do_restore ;;
    4) do_factory ;;
    *) msg "   Hasta luego." ;;
  esac
}

