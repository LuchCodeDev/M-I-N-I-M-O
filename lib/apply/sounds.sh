#@ lib/apply/sounds.sh — Tema de sonidos
apply_sounds() {
  say "Sonidos · $(name_of SOUNDS "$S_SONIDOS")"
  if [[ "$S_SONIDOS" == kde ]]; then kw kdeglobals Sounds Theme ocean; return 0; fi
  if ! command -v python3 >/dev/null; then
    warn "Hace falta python3 para crear los sonidos; se usan los de KDE."
    kw kdeglobals Sounds Theme ocean; return 0
  fi
  local dir="$D/sounds/minimo-$S_SONIDOS"
  if [[ ! -f "$dir/stereo/desktop-login.wav" ]]; then
    printf "$(T '  %scomponiendo sonidos (unos segundos)…%s\n')" "$DIM" "$R"
    payload sounds.py > "$TMPROOT/sounds.py"
    rm -rf -- "$dir"
    if ! python3 -I "$TMPROOT/sounds.py" "$S_SONIDOS" "$dir" 2>/dev/null; then
      warn "No se pudieron crear los sonidos; se usan los de KDE."
      kw kdeglobals Sounds Theme ocean; return 0
    fi
  fi
  kw kdeglobals Sounds Theme "minimo-$S_SONIDOS"
  return 0
}

