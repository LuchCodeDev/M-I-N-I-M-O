#@ lib/flows.sh — Flujos: instalar, reconfigurar y menú principal
# =========================================================================================
#  Flujos
# =========================================================================================
# Pasos del asistente, en orden, con la marca que los salta si llegaron por la línea de comandos
STEPS=(modo:F_MODO acento:F_ACENTO fondo:F_FONDO carpetas:F_CARPETAS botones:F_BOTONES cursor:F_CURSOR dolphin:F_DOLPHIN
       barras:F_BARRA entornos:F_ENTORNOS icono:F_ICONO menu:F_MENU buscador:F_BUSCADOR anim:F_ANIM
       widgets:F_WIDGETS fuente:F_FUENTE terminal:F_TERMINAL sonidos:F_SONIDOS)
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
    "step_$step" "$(printf '%s / %s  ' "$((i+1))" "$n")"
    if [[ $GO_BACK -eq 1 ]]; then dir=-1; else dir=1; fi
    i=$((i + dir)); (( i < first )) && { i=$first; dir=1; }
  done
  ALLOW_BACK=0; GO_BACK=0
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
  local n
  while true; do
    header
    printf "$(T '\n   %sReconfigurar%s  %s— elige qué quieres cambiar%s\n\n')" "$B" "$R" "$DIM" "$R"
    summary_lines 1
    printf "$(T '\n     A   %sAplicar cambios%s\n     0   Salir sin cambios\n')" "$B" "$R"
    printf "$(T '\n   %sElige 1-17, A o 0:%s ')" "$DIM" "$R"
    read -r n || n=0
    ALLOW_BACK=1   # dentro de cada opción, 0 vuelve a esta lista sin cambiarla
    case "$n" in
      1) step_modo "" ;; 2) step_acento "" ;; 3) step_fondo ""; [[ $GO_BACK -eq 1 ]] || FONDO_ELEGIDO=1 ;; 4) step_carpetas "" ;;
      5) step_botones "" ;; 6) step_cursor "" ;; 7) step_dolphin "" ;; 8) step_barras "" ;; 9) step_entornos "" ;;
      10) step_icono "" ;; 11) step_menu "" ;; 12) step_buscador "" ;; 13) step_anim "" ;; 14) step_widgets "" ;;
      15) step_fuente "" ;; 16) step_terminal "" ;; 17) step_sonidos "" ;;
      a|A) ALLOW_BACK=0; apply_all reconfig; return 0 ;;
      0|"") msg "   Sin cambios."; return 0 ;;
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

