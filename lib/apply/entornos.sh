#@ lib/apply/entornos.sh — Entornos (actividades de KDE)
apply_entornos() {  # entornos = actividades de KDE, con nombre e ícono propios
  local ids=() all cur id i
  local names_es=("Normal" "Desarrollador" "Juegos" "Multimedia") names_en=("Normal" "Developer" "Gaming" "Media")
  local keys=(normal dev juegos multimedia)
  IFS=, read -r -a ids <<<"$ENT_IDS"
  all=$(am ListActivities)
  if [[ "$S_ENTORNOS" == si ]]; then
    say "Entornos de escritorio"
    if [[ -z "$all" ]]; then warn "No se encontró el gestor de actividades de KDE; se omiten los entornos."; return 0; fi
    for i in 0 1 2 3; do
      id="${ids[$i]:-}"
      if [[ -z "$id" ]] || ! grep -qx "$id" <<<"$all"; then
        id=""
        if [[ $i -eq 0 && $(grep -c . <<<"$all") -eq 1 ]]; then      # tu escritorio actual pasa a ser «Normal»
          id=$(am CurrentActivity); ENT_ORIG=$(am ActivityName "$id")
        else
          id=$(am AddActivity "${names_es[$i]}")
        fi
      fi
      [[ -n "$id" ]] || continue
      ids[i]="$id"
      if [[ "$UI" == es ]]; then am SetActivityName "$id" "${names_es[$i]}" >/dev/null; else am SetActivityName "$id" "${names_en[$i]}" >/dev/null; fi
      am SetActivityIcon "$id" "minimo-entorno-${keys[$i]}-$ENT_STAMP" >/dev/null
    done
    ENT_IDS=$(IFS=,; echo "${ids[*]}")
  elif [[ -n "$ENT_IDS" ]]; then
    say "Entornos de escritorio · $(name_of ENTORNOS no)"
    remove_entornos
  fi
  return 0
}

remove_entornos() {  # quita los entornos creados por Minimo (tus ventanas vuelven al principal)
  local ids=() i
  [[ -n "$ENT_IDS" ]] || return 0
  IFS=, read -r -a ids <<<"$ENT_IDS"
  if [[ -n "${ids[0]:-}" ]]; then
    am SetCurrentActivity "${ids[0]}" >/dev/null
    if [[ -n "$ENT_ORIG" ]]; then am SetActivityName "${ids[0]}" "$ENT_ORIG" >/dev/null; fi
  fi
  for i in 1 2 3; do
    if [[ -n "${ids[$i]:-}" ]]; then am RemoveActivity "${ids[$i]}" >/dev/null; fi
  done
  ENT_IDS=""; ENT_ORIG=""
  return 0
}

