#@ lib/ui.sh — Búsqueda en tablas, cabecera y lectura de opciones
find_by_key() {  # nombre-del-array clave → índice (vacío si no existe)
  local -n arr=$1; local i
  for i in "${!arr[@]}"; do
    if [[ "$(field "${arr[$i]}" 1)" == "$2" ]]; then echo "$i"; return 0; fi
  done
  return 0
}
row_of() { local -n arr=$1; local i; i=$(find_by_key "$1" "$2"); echo "${arr[${i:-0}]}"; }

INTERACTIVE=0; if [[ -t 0 && -t 1 ]]; then INTERACTIVE=1; fi
ALLOW_BACK=0   # 1: en esta pantalla se puede escribir 0 para volver a la anterior
GO_BACK=0      # la última pantalla terminó con «volver» (su opción no cambió)
back_hint() { [[ $ALLOW_BACK -eq 1 ]] && printf ' · %s' "$(T '0 = volver')"; return 0; }

header() {
  clear 2>/dev/null || true
  printf '\n\n      %sM   I   N   I   M   O%s\n' "$B" "$R"
  printf "$(T '      %stema minimalista para KDE Plasma 6%s\n')" "$DIM" "$R"
  printf '      %s─────────────────────────────────%s\n' "$DIM" "$R"
}

ask_num() {  # máximo, índice por defecto → índice elegido (-1 = volver)
  local max=$1 def=$2 n
  while true; do
    printf "$(T '\n   %sElige 1-%s%s (Enter = %s): ')" "$DIM" "$max$(back_hint)" "$R" "$((def+1))" >&2
    read -r n || n=""
    if [[ -z "$n" ]]; then echo "$def"; return 0; fi
    if [[ "$n" == 0 && $ALLOW_BACK -eq 1 ]]; then echo -1; return 0; fi
    if [[ "$n" =~ ^[0-9]+$ ]] && (( n>=1 && n<=max )); then echo "$((n-1))"; return 0; fi
    printf "$(T '   %sOpción no válida%s\n')" "$DIM" "$R" >&2
  done
}

