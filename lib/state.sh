#@ lib/state.sh — Estado guardado, copia de seguridad y desinstalación
# --- Estado guardado ------------------------------------------------------------------
load_state() {
  [[ -f "$STATE" ]] || return 0
  local k v
  while IFS='=' read -r k v; do
    case "$k" in
      CURSOR)      [[ -n "$(find_by_key CURSORES "$v")" ]]  && S_CURSOR=$v ;;
      MODO)        [[ -n "$(find_by_key MODES "$v")" ]]     && S_MODO=$v ;;
      TONO)        [[ -n "$(find_by_key TONOS "$v")" ]]     && S_TONO=$v ;;
      ACENTO)      [[ -n "$(find_by_key ACCENTS "$v")" ]]   && S_ACENTO=$v ;;
      FONDO)       [[ -n "$(find_by_key WALLS "$v")" ]]     && S_FONDO=$v ;;
      CARPETAS)    if [[ "$v" == actual ]]; then S_ICONOS=actual   # versiones anteriores: «dejar como están»
                   elif [[ -n "$(find_by_key FOLDERS "$v")" ]]; then S_CARPETAS=$v; fi ;;
      ICONOS)      [[ -n "$(find_by_key ICON_PACKS "$v")" ]] && S_ICONOS=$v ;;
      DOLPHIN)     [[ -n "$(find_by_key DOLPHINS "$v")" ]]  && S_DOLPHIN=$v ;;
      ICONO)       if [[ -n "$(find_by_key LAUNCHERS "$v")" ]]; then S_ICONO=$v
                   elif [[ " $ICONOS_QUITADOS " == *" $v "* ]]; then S_ICONO=distro; fi ;;   # ya no existe: el logo
      ANIMACIONES) [[ -n "$(find_by_key ANIMS "$v")" ]]     && S_ANIM=$v ;;
      WIDGETS)     [[ "$v" =~ ^[a-z,]+$ ]]                    && S_WIDGETS=$v ;;
      SONIDOS)     [[ -n "$(find_by_key SOUNDS "$v")" ]]    && S_SONIDOS=$v ;;
      GATO)        [[ -n "$(find_by_key CATS "$v")" ]]      && S_GATO=$v ;;
      MENU)        [[ -n "$(find_by_key MENUS "$v")" ]]     && S_MENU=$v ;;
      BOTONES)     [[ -n "$(find_by_key BOTONES "$v")" ]]   && S_BOTONES=$v ;;
      BARRA)       [[ -n "$(find_by_key BARRAS "$v")" ]]    && S_BARRA=$v ;;
      BUSCADOR)    [[ -n "$(find_by_key BUSCADORES "$v")" ]] && S_BUSCADOR=$v ;;
      LADO)        [[ -n "$(find_by_key LADOS "$v")" ]]     && S_LADO=$v ;;
      ORDEN)       [[ "$v" =~ ^[a-z,]*$ ]]                    && S_ORDEN=$v ;;
      TIPOGRAFIA)  [[ -n "$(find_by_key FUENTES "$v")" ]]   && S_FUENTE=$v ;;
      TIPOGRAFIA_TERMINAL) [[ -n "$(find_by_key TERMFONTS "$v")" ]] && S_FUENTE_TERM=$v ;;
      PROMPT)      [[ -n "$(find_by_key PROMPTS "$v")" ]]   && S_PROMPT=$v ;;
      RESUMEN)     [[ -n "$(find_by_key RESUMENES "$v")" ]] && S_RESUMEN=$v ;;
      BARRA_APLICADA) [[ -n "$(find_by_key BARRAS "$v")" ]] && APPLIED_BARRA=$v ;;
      ENTORNOS)    [[ -n "$(find_by_key ENTORNOS "$v")" ]]  && S_ENTORNOS=$v ;;
      ENTORNOS_APLICADOS) [[ -n "$(find_by_key ENTORNOS "$v")" ]] && APPLIED_ENT=$v ;;
      ENTORNOS_IDS) [[ "$v" =~ ^[A-Za-z0-9,-]*$ ]]           && ENT_IDS=$v ;;
      ENTORNOS_NOMBRE_ORIGINAL) ENT_ORIG=${v//[$'\t\r\n']/} ;;
      TEMA)        [[ -n "$(find_by_key TEMAS "$v")" ]]     && S_TEMA=$v ;;
      BORDES)      borde_valido "$v"                         && S_BORDES=$v ;;
      BORDES_APLICADOS) borde_valido "$v"                    && APPLIED_BORDES=$v ;;
      ARCOIRIS)    [[ -n "$(find_by_key ARCOIRIS "$v")" ]]  && S_ARCOIRIS=$v ;;
      PARPADEO)    [[ -n "$(find_by_key PARPADEOS "$v")" ]] && S_PARPADEO=$v ;;
    esac
  done < "$STATE"
  return 0
}
save_state() {
  mkdir -p "$CONF_DIR"
  printf 'CURSOR=%s\nMODO=%s\nTONO=%s\nACENTO=%s\nFONDO=%s\nCARPETAS=%s\nDOLPHIN=%s\nICONO=%s\nANIMACIONES=%s\nWIDGETS=%s\nSONIDOS=%s\nGATO=%s\nMENU=%s\nBOTONES=%s\nBARRA=%s\nBUSCADOR=%s\nLADO=%s\nORDEN=%s\nTIPOGRAFIA=%s\nTIPOGRAFIA_TERMINAL=%s\nPROMPT=%s\nRESUMEN=%s\nBARRA_APLICADA=%s\nENTORNOS=%s\nENTORNOS_APLICADOS=%s\nENTORNOS_IDS=%s\nENTORNOS_NOMBRE_ORIGINAL=%s\nTEMA=%s\nBORDES=%s\nBORDES_APLICADOS=%s\nICONOS=%s\nARCOIRIS=%s\nPARPADEO=%s\n' \
    "$S_CURSOR" "$S_MODO" "$S_TONO" "$S_ACENTO" "$S_FONDO" "$S_CARPETAS" "$S_DOLPHIN" "$S_ICONO" "$S_ANIM" "$S_WIDGETS" "$S_SONIDOS" "$S_GATO" "$S_MENU" \
    "$S_BOTONES" "$S_BARRA" "$S_BUSCADOR" "$S_LADO" "$S_ORDEN" "$S_FUENTE" "$S_FUENTE_TERM" "$S_PROMPT" "$S_RESUMEN" "$S_BARRA" "$S_ENTORNOS" "$S_ENTORNOS" "$ENT_IDS" "$ENT_ORIG" \
    "$S_TEMA" "$S_BORDES" "$S_BORDES" "$S_ICONOS" "$S_ARCOIRIS" "$S_PARPADEO" > "$STATE"
}

# carpetas que Minimo puede crear (desde $HOME, de la más honda a la más alta): al restaurar se quitan
# las que no existían antes, solo si quedaron vacías
MINIMO_CARPETAS=(
  .local/share/aurorae/themes .local/share/aurorae .local/share/color-schemes .local/share/fonts
  .local/share/icons/hicolor/256x256/apps .local/share/icons/hicolor/256x256 .local/share/icons/hicolor/scalable/apps
  .local/share/icons/hicolor/scalable .local/share/icons/hicolor .local/share/icons .local/share/konsole
  .local/share/kwin/effects .local/share/kwin .local/share/kxmlgui5/dolphin .local/share/kxmlgui5/konsole .local/share/kxmlgui5
  .local/share/plasma/desktoptheme .local/share/plasma/plasmoids .local/share/plasma/wallpapers .local/share/plasma
  .local/share/sounds .local/share/wallpapers .local/state .local/bin
  .config/systemd/user/default.target.wants .config/systemd/user .config/systemd .config/autostart .cache/minimo
)
carpetas_vacias_quitar() {  # tras restaurar: las carpetas que creó Minimo y quedaron vacías
  local c lista="$BACKUP_DIR/.carpetas"
  [[ -f "$lista" ]] || return 0                       # copia de una versión anterior: no se sabe, no se toca
  for c in "${MINIMO_CARPETAS[@]}"; do
    grep -qxF -- "$c" "$lista" && continue            # ya existía antes de Minimo
    if [[ -d "$HOME/$c" && ! -L "$HOME/$c" ]]; then rmdir -- "$HOME/$c" 2>/dev/null || true; fi
  done
  return 0
}
backup_once() {
  # La copia se hace una sola vez y nunca se sobrescribe: guarda tu configuración original.
  mkdir -p "$BACKUP_DIR"
  if [[ ! -f "$BACKUP_DIR/.archivos" ]]; then
    local f fresh=1
    [[ -n "$(ls -A "$BACKUP_DIR" 2>/dev/null)" ]] && fresh=0   # copia de una versión anterior: se respeta
    for f in "${FILES[@]}"; do
      if [[ -f "$HOME/.config/$f" && ! -e "$BACKUP_DIR/$f" ]]; then cp -p "$HOME/.config/$f" "$BACKUP_DIR/$f"; fi
    done
    # Solo con una copia nueva sabemos con certeza qué archivos no existían antes
    if [[ $fresh -eq 1 ]]; then printf '%s\n' "${FILES[@]}" > "$BACKUP_DIR/.archivos"; else : > "$BACKUP_DIR/.archivos"; fi
    for f in "${MINIMO_CARPETAS[@]}"; do [[ -d "$HOME/$f" ]] && echo "$f"; done > "$BACKUP_DIR/.carpetas"
  fi
  return 0
}
run_pf() {  # papirus-folders nunca puede pedir contraseña ni tocar /usr: "sudo" falso y tiempo límite
  local PF="$HOME/.local/bin/papirus-folders"
  [[ -x "$PF" ]] || return 0
  mkdir -p "$TMPROOT/nosudo"; printf '#!/bin/sh\nexit 1\n' > "$TMPROOT/nosudo/sudo"; chmod +x "$TMPROOT/nosudo/sudo"
  PATH="$TMPROOT/nosudo:$PATH" timeout 120 "$PF" "$@" </dev/null >/dev/null 2>&1 || true
  return 0
}
mark_download() { mkdir -p "$BACKUP_DIR"; grep -qx "$1" "$BACKUP_DIR/.descargado" 2>/dev/null || echo "$1" >> "$BACKUP_DIR/.descargado"; }
was_downloaded() { grep -qx "$1" "$BACKUP_DIR/.descargado" 2>/dev/null; }
restore_folder_colors() {  # devuelve el color original de las carpetas de tu Papirus
  local cf
  for cf in "$BACKUP_DIR"/.carpetas-*; do
    if [[ -f "$cf" ]]; then run_pf -C "$(cat "$cf")" --theme "${cf##*/.carpetas-}"; rm -f "$cf"; fi
  done
  return 0
}
remove_minimo_files() {  # desinstala solo lo que Minimo creó o descargó
  restore_folder_colors
  dolphin_fast false
  fondo_vigia false
  bashrc_block false
  rm -rf -- "$D/plasma/plasmoids/org.minimo.clock" "$D/plasma/plasmoids/org.minimo.monitor" \
            "$D/plasma/desktoptheme/minimo" "$D/wallpapers/Minimo" "$D/fonts/Minimo" \
            "$D/sounds/minimo-cristal" "$D/sounds/minimo-madera" \
            "$D/kwin/effects/minimo_ventanas" "$D/kwin/effects/minimo_minimizar" "$D/kwin/effects/minimo_menus" \
            "$D/plasma/wallpapers/org.minimo.fondo" "$D/aurorae/themes/MinimoCirculos" "$D/plasma/plasmoids/org.minimo.entornos"
  rm -f -- "$D/icons/hicolor/scalable/apps/"minimo-entorno-*
  rm -f -- "$D/color-schemes/Minimo.colors" "$D/color-schemes/MinimoClaro.colors" \
           "$D/konsole/Minimo.profile" "$D/konsole/Minimo.colorscheme" "$D/icons/hicolor/scalable/apps/"minimo-menu-* "$D/icons/hicolor/256x256/apps/"minimo-menu-*
  if was_downloaded papirus; then rm -rf -- "$D/icons/Papirus" "$D/icons/Papirus-Dark"; fi
  if was_downloaded papirus-folders; then rm -f -- "$HOME/.local/bin/papirus-folders"; rm -rf -- "$HOME/.config/papirus-folders"; fi
  rm -f "$BACKUP_DIR/.descargado" "$HOME/.cache/icon-cache.kcache" "$HOME/.cache/plasma_theme_minimo"*
  rm -f "$HOME/.config/autostart/minimo-ajuste-inicial.desktop"; efecto_vigia false; rm -rf -- "$D/minimo"
  iconos_quitar; rm -rf -- "$ICONOS_CACHE"                                            # packs de íconos
  tema_quitar; rm -rf -- "$TEMA_CACHE"; rmdir "${TEMA_CACHE%/*}" 2>/dev/null || true   # temas descargados
  fc-cache -f "$D/fonts" >/dev/null 2>&1 || true
  carpetas_vacias_quitar
  return 0
}
save_user_xmlgui() {  # si ya tenías tu propia barra de Dolphin/Konsole, se guarda antes de cambiarla
  local f="$1" rel="${1#"$XG"/}"
  if [[ -f "$f" ]] && ! is_ours "$f" && [[ ! -e "$BACKUP_DIR/kxmlgui5/$rel" ]]; then
    mkdir -p "$BACKUP_DIR/kxmlgui5/$(dirname "$rel")"; cp -p "$f" "$BACKUP_DIR/kxmlgui5/$rel"
  fi
  return 0
}

