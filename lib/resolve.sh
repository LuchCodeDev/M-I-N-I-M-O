#@ lib/resolve.sh — Valores derivados de las opciones (colores, nombres)
# --- Valores derivados de las opciones ---------------------------------------------
resolve() {
  local a f
  a=$(row_of ACCENTS "$S_ACENTO")
  A_NAME=$(field "$a" 2)
  if [[ "$S_MODO" == "claro" ]]; then
    ACC=$(field "$a" 8); ACCH=$(field "$a" 9); ACCD=$(field "$a" 10); ACCHEX=$(field "$a" 11); SELFG=$(field "$a" 12)
    INK="#262b35"; SOFT="#4a5263"; VIG="0.10"; SCHEME=MinimoClaro; ICON_THEME=Papirus; ICON_FALLBACK=breeze
  else
    ACC=$(field "$a" 3); ACCH=$(field "$a" 4); ACCD=$(field "$a" 5); ACCHEX=$(field "$a" 6); SELFG=$(field "$a" 7)
    INK="#eef1f6"; SOFT="#c3cad6"; VIG="0.35"; SCHEME=Minimo; ICON_THEME=Papirus-Dark; ICON_FALLBACK=breeze-dark
  fi
  case "$S_GATO" in                 # color del gato y de las siluetas del menú
    negro)  ICONO_TINTA=negro ;;
    blanco) ICONO_TINTA=blanco ;;
    *)      if [[ "$S_MODO" == claro ]]; then ICONO_TINTA=negro; else ICONO_TINTA=blanco; fi ;;
  esac
  if [[ "$ICONO_TINTA" == blanco ]]; then GATO_HEX="#f4f6fa"; else GATO_HEX="#111317"; fi
  if [[ "$S_MODO" == claro ]]; then
    TB="#eceff3"; TBI="#f2f4f7"; TXT_RGB="38,43,53"; TXTI_RGB="120,128,142"; CI="#c3c8d1"; GREY="#9aa1ad"
  else
    TB="#2b313c"; TBI="#272c36"; TXT_RGB="228,231,238"; TXTI_RGB="128,136,151"; CI="#59606e"; GREY="#8a919e"
  fi
  # tono del tema: tiñe los fondos (esquema de colores, Konsole y barra de título) con la paleta elegida
  TONE_H=""; TONE_S=""
  if [[ "$S_TONO" != neutro ]]; then
    read -r TONE_H TONE_S <<<"$(tone_params "$S_MODO" "$S_TONO")"
    TB=$(tint_hex "$TB"); TBI=$(tint_hex "$TBI"); CI=$(tint_hex "$CI")
  fi
  if [[ "$S_BOTONES" == discreto ]]; then C_CLOSE="$GREY"; C_MIN="$GREY"; C_MAX="$GREY"
  else C_CLOSE="#e5675e"; C_MIN="#e5b54c"; C_MAX="#6dbd84"; fi
  CURSOR_THEME=breeze_cursors; [[ "$S_CURSOR" == actual ]] && CURSOR_THEME=""   # «Mantener el actual»: no se toca
  if [[ "$UI" == es ]]; then
    L_MEM="MEMORIA"; L_DISK="DISCO"; L_PROC="PROCESOS"; L_UP="ENCENDIDO"; L_IGPU="GPU INTEGRADA"; L_SLEEP="en reposo"
    L_FXW="Ventanas"; L_FXM="Minimizar"; L_FXP="Menús"; L_ENT="Entornos"; L_ENTD="Cambia entre tus entornos de escritorio"
  else
    L_MEM="MEMORY"; L_DISK="DISK"; L_PROC="PROCESSES"; L_UP="UPTIME"; L_IGPU="INTEGRATED GPU"; L_SLEEP="sleeping"
    L_FXW="Windows"; L_FXM="Minimize"; L_FXP="Menus"; L_ENT="Environments"; L_ENTD="Switch between your desktop environments"
  fi
  AUTO=false; GLOW="$ACCHEX"
  if [[ "$S_ACENTO" == auto ]]; then
    AUTO=true
    if [[ "$S_MODO" == claro ]]; then GLOW="#ffffff"; else GLOW="#dfe6f2"; fi
  fi
  WALL_KEY="$S_FONDO"; [[ "$WALL_KEY" == "acento" ]] && WALL_KEY=$(field "$a" 13)
  [[ "$WALL_KEY" == "actual" ]] && WALL_KEY=pizarra      # solo para los colores de las plantillas
  read -r -a WC <<<"${WPAL[$S_MODO:$WALL_KEY]}"
  f=$(row_of FOLDERS "$S_CARPETAS")
  F_COLOR=$(field "$f" 3)
  if [[ -z "$F_COLOR" ]]; then
    if [[ "$AUTO" == true ]]; then   # automático: carpetas a juego con el fondo elegido
      case "$WALL_KEY" in
        azul) F_COLOR=blue ;; verde) F_COLOR=green ;; morado) F_COLOR=violet ;; amarillo) F_COLOR=yellow ;;
        naranja) F_COLOR=orange ;; rojo) F_COLOR=red ;; cian) F_COLOR=cyan ;; gris) F_COLOR=grey ;; *) F_COLOR=bluegrey ;;
      esac
    else
      F_COLOR=$(field "$a" 14)
    fi
  fi
  return 0
}

name_of() { T "$(field "$(row_of "$1" "$2")" 2)"; }
swatch_for() {  # tipo clave → color RGB de muestra
  local r
  case "$1" in
    tono)     local t="$2" c; [[ "$t" == neutro ]] && t=pizarra
              read -r -a c <<<"${WPAL[$S_MODO:$t]}"; hex2rgb "${c[1]}" ;;
    acento)   r=$(row_of ACCENTS "$2"); if [[ "$S_MODO" == claro ]]; then field "$r" 8; else field "$r" 3; fi ;;
    fondo)    local k="$2" c
              if [[ "$k" == actual ]]; then echo "120,124,132"; return 0; fi
              [[ "$k" == acento ]] && k=$(field "$(row_of ACCENTS "$S_ACENTO")" 13)
              read -r -a c <<<"${WPAL[$S_MODO:$k]}"; hex2rgb "${c[1]}" ;;
    borde)    if [[ "$2" == personalizado ]]; then
                if [[ "$S_BORDES" == \#* ]]; then hex2rgb "$S_BORDES"; else echo "120,124,132"; fi
              else r=$(row_of ACCENTS "$2"); if [[ "$S_MODO" == claro ]]; then field "$r" 8; else field "$r" 3; fi; fi ;;
    carpetas) if [[ "$2" == actual ]]; then echo "120,124,132"; return 0; fi
              r=$(row_of FOLDERS "$2"); r=$(field "$r" 4)
              if [[ -z "$r" ]]; then swatch_for acento "$S_ACENTO"; else echo "$r"; fi ;;
  esac
}

