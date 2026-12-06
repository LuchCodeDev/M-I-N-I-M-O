#@ lib/apply/terminal.sh — Terminal: prompt minimalista y resumen del sistema al abrir Konsole
# Todo vive en ~/.local/share/minimo; en ~/.bashrc solo se agrega un bloque marcado que lo carga.
TERM_DIR="$D/minimo"
FASTFETCH_BIN="$TERM_DIR/bin/fastfetch"
BASHRC_BEGIN="# >>> minimo: terminal >>>"
BASHRC_END="# <<< minimo: terminal <<<"

fastfetch_cmd() {  # el fastfetch del sistema o, si no hay, el que descargó Minimo
  command -v fastfetch 2>/dev/null && return 0
  [[ -x "$FASTFETCH_BIN" ]] && echo "$FASTFETCH_BIN"
  return 0
}

install_fastfetch() {  # sin sudo: se baja la versión oficial a ~/.local/share/minimo/bin
  [[ -n "$(fastfetch_cmd)" ]] && return 0
  local arch TMP="$TMPROOT/fastfetch" f
  case "$(uname -m)" in
    x86_64|amd64)  arch=amd64 ;;
    aarch64|arm64) arch=aarch64 ;;
    *) warn "fastfetch no está disponible para este equipo; instálalo con: sudo apt install fastfetch"; return 1 ;;
  esac
  say "Descargando fastfetch (resumen del sistema)"
  mkdir -p "$TMP"
  if fetch "https://github.com/fastfetch-cli/fastfetch/releases/latest/download/fastfetch-linux-$arch.tar.gz" "$TMP/ff.tgz" \
     && tar -xzf "$TMP/ff.tgz" -C "$TMP" 2>/dev/null; then
    f=$(find "$TMP" -type f -name fastfetch -path '*/bin/*' 2>/dev/null | head -n1)
    if [[ -n "$f" ]] && "$f" --version >/dev/null 2>&1; then
      mkdir -p "${FASTFETCH_BIN%/*}"; cp "$f" "$FASTFETCH_BIN"; chmod +x "$FASTFETCH_BIN"
      mark_download fastfetch
    fi
  fi
  rm -rf -- "$TMP"
  if [[ ! -x "$FASTFETCH_BIN" ]]; then
    warn "No se pudo descargar fastfetch; instálalo con: sudo apt install fastfetch"; return 1
  fi
  return 0
}

term_has_nerd() {  # ¿la tipografía de Konsole trae íconos Nerd Font?
  local font; font=$(ini_get "$D/konsole/Minimo.profile" Appearance Font)
  if [[ -z "$font" ]]; then
    local prev; prev=$(ini_get "$BACKUP_DIR/konsolerc" "Desktop Entry" DefaultProfile)
    [[ -n "$prev" && "$prev" != Minimo.profile ]] && font=$(ini_get "$D/konsole/$prev" Appearance Font)
  fi
  [[ "$font" == *[Nn]erd* ]]
}

fastfetch_template() {  # $1 = 1 con íconos Nerd Font · el color de acento queda como __ACC__ (r;g;b)
  local icons=$1 rows i key lab ic mod w=0 line top mid bot
  if [[ "$UI" == es ]]; then
    rows=("Usuario|f007|{\"type\": \"title\", \"format\": \"{1}@{2}\"}" "Sistema|f17c|{\"type\": \"os\"}"
          "Kernel|f013|{\"type\": \"kernel\"}" "Escritorio|f2d0|{\"type\": \"de\"}" "Paquetes|f187|{\"type\": \"packages\"}"
          "Terminal|f120|{\"type\": \"terminal\"}" "Shell|f489|{\"type\": \"shell\"}" "-"
          "CPU|f2db|{\"type\": \"cpu\"}" "GPU|f26c|{\"type\": \"gpu\"}" "Memoria|f1c0|{\"type\": \"memory\"}"
          "Disco|f0a0|{\"type\": \"disk\", \"folders\": \"/\"}" "Encendido|f017|{\"type\": \"uptime\"}")
  else
    rows=("User|f007|{\"type\": \"title\", \"format\": \"{1}@{2}\"}" "System|f17c|{\"type\": \"os\"}"
          "Kernel|f013|{\"type\": \"kernel\"}" "Desktop|f2d0|{\"type\": \"de\"}" "Packages|f187|{\"type\": \"packages\"}"
          "Terminal|f120|{\"type\": \"terminal\"}" "Shell|f489|{\"type\": \"shell\"}" "-"
          "CPU|f2db|{\"type\": \"cpu\"}" "GPU|f26c|{\"type\": \"gpu\"}" "Memory|f1c0|{\"type\": \"memory\"}"
          "Disk|f0a0|{\"type\": \"disk\", \"folders\": \"/\"}" "Uptime|f017|{\"type\": \"uptime\"}")
  fi
  for i in "${rows[@]}"; do lab=${i%%|*}; (( ${#lab} > w )) && w=${#lab}; done
  line=$(printf '%*s' "$((w + 4))" "" | sed 's/ /\\u2500/g')            # bordes de la caja (arriba, en medio y abajo)
  top="\\u256d$line\\u256e"; mid="\\u251c$line\\u2524"; bot="\\u2570$line\\u256f"
  printf '// acc __ACC__\n'
  printf '// Minimo: resumen del sistema al abrir Konsole (lo genera minimo.sh)\n'
  printf '{\n  "logo": {"padding": {"top": 1, "left": 1, "right": 3}, "color": {"1": "38;2;__ACC__"}},\n'
  printf '  "display": {"separator": " ", "color": {"keys": "38;2;__ACC__"}},\n'
  printf '  "modules": [\n'
  printf '    {"type": "custom", "format": "{#38;2;__ACC__}%s"},\n' "$top"
  for i in "${rows[@]}"; do
    if [[ "$i" == - ]]; then printf '    {"type": "custom", "format": "{#38;2;__ACC__}%s"},\n' "$mid"; continue; fi
    lab=${i%%|*}; ic=${i#*|}; ic=${ic%%|*}; mod=${i#*|*|}
    if [[ "$icons" == 1 ]]; then ic="\\u$ic"; else ic="\\u2022"; fi
    key=$(printf '\\u2502 %s %-*s \\u2502' "$ic" "$w" "$lab")
    printf '    %s, "key": "%s"},\n' "${mod%\}}" "$key"
  done
  printf '    {"type": "custom", "format": "{#38;2;__ACC__}%s"},\n' "$bot"
  printf '    "break",\n    {"type": "colors", "symbol": "circle"}\n  ]\n}\n'
}

terminal_bashrc() {  # el script que carga ~/.bashrc (solo en terminales interactivas)
  local acc=${ACC//,/;}
  printf '# Minimo: terminal (lo genera minimo.sh; para cambiarlo usa Reconfigurar, opción Terminal)\n'
  printf '[[ $- == *i* ]] || return 0\n'
  printf "MINIMO_ACC_DEF='%s'\nMINIMO_PROMPT=%s\nMINIMO_RESUMEN=%s\n" "$acc" \
    "$([[ $S_PROMPT == minimo ]] && echo 1 || echo 0)" "$([[ $S_RESUMEN == si ]] && echo 1 || echo 0)"
  printf "MINIMO_DIR='%s'\n" "$(printf '%s' "$TERM_DIR" | sed "s/'/'\\\\''/g")"
  cat <<'RCEOF'

__minimo_acc() {  # color de acento actual de Plasma (si es automático, sigue a tu fondo)
  local l g=0 a=""
  if [[ -r "$HOME/.config/kdeglobals" ]]; then
    while IFS= read -r l || [[ -n "$l" ]]; do
      case "$l" in
        "[General]") g=1 ;;
        "["*) g=0 ;;
        AccentColor=*) [[ $g == 1 ]] && a=${l#AccentColor=} ;;
      esac
    done < "$HOME/.config/kdeglobals"
  fi
  a=${a//[[:space:]]/}
  if [[ "$a" =~ ^([0-9]{1,3}),([0-9]{1,3}),([0-9]{1,3})(,[0-9]{1,3})?$ ]]; then
    MINIMO_ACC="${BASH_REMATCH[1]};${BASH_REMATCH[2]};${BASH_REMATCH[3]}"
  elif [[ "$a" =~ ^#([0-9a-fA-F]{2})([0-9a-fA-F]{2})([0-9a-fA-F]{2})$ ]]; then
    MINIMO_ACC="$((16#${BASH_REMATCH[1]}));$((16#${BASH_REMATCH[2]}));$((16#${BASH_REMATCH[3]}))"
  else
    MINIMO_ACC=$MINIMO_ACC_DEF
  fi
}
__minimo_acc

# Prompt: usuario (acento) @máquina (tenue) y carpeta; escribes en la línea de abajo.
# El signo se pone rojo si el último comando falló.
if [[ $MINIMO_PROMPT == 1 && "${TERM:-dumb}" != linux && "${TERM:-dumb}" != dumb ]]; then
  if [[ "${LC_ALL:-${LC_CTYPE:-${LANG:-}}}" =~ [Uu][Tt][Ff]-?8 ]]; then __minimo_sig=$'\u276f'; else __minimo_sig='>'; fi
  PROMPT_DIRTRIM=3
  __minimo_ps1() {
    local s=$? c v=""
    if [[ $s == 0 ]]; then c="\[\e[38;2;${MINIMO_ACC}m\]"; else c="\[\e[31m\]"; fi
    [[ -n "${VIRTUAL_ENV:-}" ]] && v="\[\e[2m\](${VIRTUAL_ENV##*/})\[\e[0m\] "
    PS1="${v}\[\e[1;38;2;${MINIMO_ACC}m\]\u\[\e[0;2m\]@\h\[\e[0m\]  \w\n${c}${__minimo_sig}\[\e[0m\] "
    return $s
  }
  [[ "${PROMPT_COMMAND:-}" == *__minimo_ps1* ]] || PROMPT_COMMAND="__minimo_ps1${PROMPT_COMMAND:+;$PROMPT_COMMAND}"
fi

# Resumen del sistema: solo en una ventana o pestaña nueva de Konsole (no en el panel de Dolphin ni en subshells)
if [[ $MINIMO_RESUMEN == 1 && -n "${KONSOLE_VERSION:-}" && -z "${MINIMO_RESUMEN_VISTO:-}" ]]; then
  export MINIMO_RESUMEN_VISTO=1
  __minimo_padre=""
  [[ -r /proc/$PPID/comm ]] && read -r __minimo_padre < "/proc/$PPID/comm"
  if [[ "$__minimo_padre" == konsole ]]; then
    __minimo_ff=$(command -v fastfetch 2>/dev/null) || __minimo_ff="$MINIMO_DIR/bin/fastfetch"
    if [[ -x "$__minimo_ff" && -r "$MINIMO_DIR/fastfetch.plantilla" ]]; then
      __minimo_l=""
      [[ -r "$MINIMO_DIR/fastfetch.jsonc" ]] && read -r __minimo_l < "$MINIMO_DIR/fastfetch.jsonc"
      if [[ "$__minimo_l" != "// acc $MINIMO_ACC" ]]; then   # cambió el acento: se rehace la configuración
        sed "s/__ACC__/$MINIMO_ACC/g" "$MINIMO_DIR/fastfetch.plantilla" > "$MINIMO_DIR/fastfetch.jsonc" 2>/dev/null
      fi
      "$__minimo_ff" -c "$MINIMO_DIR/fastfetch.jsonc" 2>/dev/null
    fi
  fi
  unset __minimo_padre __minimo_ff __minimo_l
fi
RCEOF
}

bashrc_block() {  # true: agrega (una vez) el bloque que carga Minimo en ~/.bashrc · false: lo quita
  local rc="$HOME/.bashrc"
  if [[ "$1" == true ]]; then
    grep -qxF "$BASHRC_BEGIN" "$rc" 2>/dev/null && return 0
    if [[ -f "$rc" && ! -e "$BACKUP_DIR/bashrc" ]]; then mkdir -p "$BACKUP_DIR"; cp -p "$rc" "$BACKUP_DIR/bashrc"; fi
    if [[ -s "$rc" && -n "$(tail -c1 "$rc")" ]]; then echo >> "$rc"; fi
    # shellcheck disable=SC2016  # $HOME se escribe tal cual: lo expande bash al abrir la terminal
    printf '%s\n[ -f "$HOME/.local/share/minimo/terminal.sh" ] && . "$HOME/.local/share/minimo/terminal.sh"\n%s\n' \
      "$BASHRC_BEGIN" "$BASHRC_END" >> "$rc"
  elif [[ -f "$rc" ]] && grep -qxF "$BASHRC_BEGIN" "$rc"; then
    local tmp; tmp=$(mktemp "$rc.minimo.XXXXXX")
    awk -v b="$BASHRC_BEGIN" -v e="$BASHRC_END" '$0 == b {skip=1; next} skip && $0 == e {skip=0; next} !skip' "$rc" > "$tmp"
    cat "$tmp" > "$rc"; rm -f "$tmp"      # cat > conserva permisos y enlaces de tu .bashrc
  fi
  return 0
}

apply_terminal() {
  say "Terminal · $(terminal_text)"
  rm -f "$TERM_DIR/fastfetch.jsonc"            # se rehace con el acento nuevo al abrir Konsole
  if [[ "$S_RESUMEN" == si ]]; then
    install_fastfetch || true
    mkdir -p "$TERM_DIR"
    fastfetch_template "$(term_has_nerd && echo 1 || echo 0)" > "$TERM_DIR/fastfetch.plantilla"
  else
    rm -f "$TERM_DIR/fastfetch.plantilla"
  fi
  if [[ "$S_PROMPT" == minimo || "$S_RESUMEN" == si ]]; then
    mkdir -p "$TERM_DIR"
    terminal_bashrc > "$TERM_DIR/terminal.sh"
    bashrc_block true
  else
    rm -f "$TERM_DIR/terminal.sh"
    bashrc_block false
  fi
  return 0
}
