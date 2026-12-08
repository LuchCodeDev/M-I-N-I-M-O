#@ lib/apply/all.sh — Orquestación: aplicar todo
apply_layout() {  # instalar: barras nuevas, fondo y widgets
  say "Barras, fondo y widgets"
  plasma_js "$(panels_js)
$(wallpaper_js)"
  translucent_panels
}

apply_refresh() {  # reconfigurar: las barras solo se rehacen si cambiaste esa opción
  if [[ "$S_BARRA" != "$APPLIED_BARRA" || "$S_ENTORNOS" != "$APPLIED_ENT" ]]; then
    say "Barras · $(name_of BARRAS "$S_BARRA")"
    plasma_js "$(panels_js)
$(wallpaper_js)"
    translucent_panels
    return 0
  fi
  say "Actualizando fondo, widgets y menú"
  plasma_js "$(wallpaper_js)
panels().forEach(function (p) {
  p.widgets(\"org.kde.plasma.kickoff\").forEach(function (k) {
$(kickoff_js)
  });
  p.widgets(\"org.minimo.entornos\").forEach(function (en) {   // versiones anteriores los ocultaban con una barra
    en.currentConfigGroup = [\"General\"];
    en.writeConfig(\"onlyOpen\", false);
  });
});"
}

fondo_vigia() {  # true: cambiar el fondo con «Imagen» o «Establecer como fondo» ya no quita el reloj ni los widgets,
                 # y el fondo que elijas en un entorno pasa a los demás (pantalla por pantalla)
  local u="$HOME/.config/systemd/user" sh="$D/minimo/fondo-vigia.sh" esc
  local st="${XDG_STATE_HOME:-$HOME/.local/state}/minimo/fondo-sincronizado"
  if [[ "$1" == true ]]; then
    command -v systemctl >/dev/null || return 0
    mkdir -p "$u" "$D/minimo"
    payload fondo-vigia.sh > "$sh"; chmod +x "$sh"
    esc=${sh//%/%%}
    printf '[Unit]\nDescription=Minimo: conserva el reloj y los widgets al cambiar el fondo y lo sincroniza entre entornos\n\n[Path]\nPathChanged=%%h/.config/plasma-org.kde.plasma.desktop-appletsrc\n\n[Install]\nWantedBy=default.target\n' > "$u/minimo-fondo.path"
    printf '[Unit]\nDescription=Minimo: conserva el reloj y los widgets al cambiar el fondo y lo sincroniza entre entornos\n\n[Service]\nType=oneshot\nNice=10\nExecStart=/bin/sh "%s"\n' "$esc" > "$u/minimo-fondo.service"
    systemctl --user daemon-reload >/dev/null 2>&1 || true
    systemctl --user enable --now minimo-fondo.path >/dev/null 2>&1 || true
  else
    if [[ -f "$u/minimo-fondo.path" || -f "$u/minimo-fondo.service" ]]; then
      systemctl --user disable --now minimo-fondo.path >/dev/null 2>&1 || true
      rm -f "$u/minimo-fondo.path" "$u/minimo-fondo.service"
      systemctl --user daemon-reload >/dev/null 2>&1 || true
    fi
    # sin systemd de usuario a mano (p. ej., por SSH), «disable» no corre: el enlace se quita igual
    rm -f "$u/"*.wants/minimo-fondo.path "$u/"*.wants/minimo-fondo.service
    rm -f "$st"   # el último fondo repartido entre entornos
    rmdir "${st%/*}" 2>/dev/null || true
  fi
  return 0
}

apply_all() {  # $1 = install | reconfig
  [[ -n "${F_FONDO:-}" ]] && FONDO_ELEGIDO=1
  backup_once                     # la copia, antes de cualquier cambio
  resolve
  local paso
  for paso in apply_files apply_downloads apply_tema apply_folders apply_look apply_anim apply_konsole apply_terminal \
              apply_buttons apply_bordes apply_dolphin apply_krunner apply_entornos apply_sounds oneshot_fix; do
    APLICANDO=$paso; "$paso"        # si se corta aquí, al salir se explica cómo seguir
  done
  if [[ "$1" == install ]]; then APLICANDO=apply_layout; apply_layout; else APLICANDO=apply_refresh; apply_refresh; fi
  APLICANDO=save_state; save_state
  restart_shell
  APLICANDO=fondo_vigia; fondo_vigia true
  APLICANDO=""
  say "Listo ✦ Minimo"
  summary_lines 0
  printf "$(T '\n  %sSi algo no cambió, cierra sesión y vuelve a entrar.%s\n')" "$DIM" "$R"
}

