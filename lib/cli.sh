#@ lib/cli.sh — Argumentos de línea de comandos y punto de entrada
# --- Argumentos -----------------------------------------------------------------------------
# Para pruebas: MINIMO_SOURCE_ONLY=1 carga todas las funciones sin ejecutar nada.
# shellcheck disable=SC2317  # exit solo se usa si el archivo se ejecuta en vez de cargarse
if [[ -n "${MINIMO_SOURCE_ONLY:-}" ]]; then return 0 2>/dev/null || exit 0; fi
load_state
ACTION=""; YES=0
show_help() {
  if [[ "$UI" == es ]]; then cat <<'HELPEOF'
  Minimo — tema minimalista para KDE Plasma 6

  bash minimo.sh                  menú principal
  bash minimo.sh --reconfigurar   cambiar solo algunas opciones
  bash minimo.sh --restaurar      volver a tu configuración de antes de Minimo
  bash minimo.sh --fabrica        restablecer KDE Plasma como recién instalado
  bash minimo.sh --reconstruir-efecto   volver a compilar el efecto de los bordes animados (tras actualizar Plasma)
  Sin menú: --cursor actual --modo claro --tono azul --acento azul --fondo morado --carpetas acento --botones color
            --dolphin kde --barras dos --icono gato --color-icono automatico --menu minimal
            --buscador minimal --animaciones minimo --widgets reloj,cpu,ram,gpu,disco,procesos,encendido
            --lado derecha --orden ram,cpu,disco --tipografia minimo --tipografia-terminal mononoki
            --prompt minimo --resumen si
            --entornos si --sonidos cristal --tema orchis --bordes tema --si
            --tema minimo|orchis|graphite|gently
            --icono distro|gato|una imagen: arch, arch-color, debian, fedora, linux, linux-color, linux2, linux3, mandriva, mint,
                                mint-colot, nube-linux, opensuce, opensuce-color, redhat, redhat-color, ubuntu,
                                ubuntu-color, windows, windows-color, zorin
            --color-icono automatico|blanco|negro   (el gato y las siluetas; --gato también vale)
            --iconos papirus|colloid|tela|kora|actual   --carpetas acento|original|azul|rojo|…
            --bordes no|tema|acento|arcoiris|azul|#5e81ac   (azul o cualquier color del acento, o uno propio)
            --arcoiris estatico|lento|medio|rapido   --parpadeo si|no   (arcoíris en movimiento y parpadeo suave)
            --instalar-efecto   con bordes de color, instala el efecto «Rounded Corners» si falta
                                (sudo te pedirá tu contraseña; sin esta opción, --si nunca usa sudo)
HELPEOF
  else cat <<'HELPEOF'
  Minimo — minimal theme for KDE Plasma 6

  bash minimo.sh                  main menu
  bash minimo.sh --reconfigurar   change only some options
  bash minimo.sh --restaurar      go back to your settings from before Minimo
  bash minimo.sh --fabrica        reset KDE Plasma as freshly installed
  bash minimo.sh --reconstruir-efecto   rebuild the animated-borders effect (after a Plasma update)
  Without menu: --cursor actual --modo claro --tono azul --acento azul --fondo morado --carpetas acento --botones color
            --dolphin kde --barras dos --icono gato --color-icono automatico --menu minimal
            --buscador minimal --animaciones minimo --widgets reloj,cpu,ram,gpu,disco,procesos,encendido
            --lado derecha --orden ram,cpu,disco --tipografia minimo --tipografia-terminal mononoki
            --prompt minimo --resumen si
            --entornos si --sonidos cristal --tema orchis --bordes tema --si
            --tema minimo|orchis|graphite|gently
            --icono distro|gato|an image: arch, arch-color, debian, fedora, linux, linux-color, linux2, linux3, mandriva, mint,
                              mint-colot, nube-linux, opensuce, opensuce-color, redhat, redhat-color, ubuntu,
                              ubuntu-color, windows, windows-color, zorin
            --color-icono automatico|blanco|negro   (the cat and the silhouettes; --gato also works)
            --iconos papirus|colloid|tela|kora|actual   --carpetas acento|original|azul|rojo|…
            --bordes no|tema|acento|arcoiris|azul|#5e81ac   (azul or any accent colour, or your own)
            --arcoiris estatico|lento|medio|rapido   --parpadeo si|no   (moving rainbow and gentle pulse)
            --instalar-efecto   with coloured borders, installs the «Rounded Corners» effect if missing
                                (sudo asks for your password; without this option, --si never uses sudo)
  (option values use the Spanish keys shown above)
HELPEOF
  fi
}
set_order() {  # --orden predeterminado | lista de widgets del monitor separados por comas
  local k
  if [[ "$1" == predeterminado ]]; then S_ORDEN=""; return 0; fi
  [[ "$1" =~ ^[a-z,]+$ ]] || { msg "Valor no válido: $1"; exit 1; }
  for k in ${1//,/ }; do
    [[ " ${MONITOR_KEYS[*]} " == *" $k "* ]] || { msg "Valor no válido: $k"; exit 1; }
  done
  S_ORDEN=$1
}
setopt() {  # array clave variable
  if [[ -z "$(find_by_key "$1" "$2")" ]]; then msg "Valor no válido: $2"; exit 1; fi
  printf -v "$3" '%s' "$2"
}
while [[ $# -gt 0 ]]; do
  case "$1" in
    --restaurar|--restore) ACTION=restore ;;
    --fabrica)             ACTION=factory ;;
    --reconfigurar)        ACTION=reconfig ;;
    --instalar)            ACTION=install ;;
    --cursor)      setopt CURSORES  "${2:-}" S_CURSOR;   F_CURSOR=1;   shift ;;
    --modo)        setopt MODES     "${2:-}" S_MODO;     F_MODO=1;     shift ;;
    --tono)        setopt TONOS     "${2:-}" S_TONO;     F_TONO=1;     shift ;;
    --acento)      setopt ACCENTS   "${2:-}" S_ACENTO;   F_ACENTO=1;   shift ;;
    --fondo)       setopt WALLS     "${2:-}" S_FONDO;    F_FONDO=1;    shift ;;
    --carpetas)    if [[ "${2:-}" == actual ]]; then S_ICONOS=actual   # como antes: no tocar los íconos
                   else setopt FOLDERS "${2:-}" S_CARPETAS; if [[ "$S_ICONOS" == actual ]]; then S_ICONOS=papirus; fi; fi
                   F_CARPETAS=1; shift ;;
    --iconos)      setopt ICON_PACKS "${2:-}" S_ICONOS; F_CARPETAS=1; shift ;;
    --dolphin)     setopt DOLPHINS  "${2:-}" S_DOLPHIN;  F_DOLPHIN=1;  shift ;;
    --icono)       if [[ " $ICONOS_QUITADOS " == *" ${2:-} "* ]]; then        # de versiones anteriores
                     msg "«$2» ya no está entre los íconos del menú; se usa el logo de tu distribución."; S_ICONO=distro
                   else setopt LAUNCHERS "${2:-}" S_ICONO; fi; F_ICONO=1; shift ;;
    --animaciones) setopt ANIMS     "${2:-}" S_ANIM;     F_ANIM=1;     shift ;;
    --widgets)     if [[ "${2:-}" =~ ^[a-z,]+$ ]]; then S_WIDGETS=$2; F_WIDGETS=1; else msg "Valor no válido: ${2:-}"; exit 1; fi; shift ;;
    --sonidos)     setopt SOUNDS    "${2:-}" S_SONIDOS;  F_SONIDOS=1;  shift ;;
    --gato|--color-icono) [[ "${2:-}" == automatico ]] && set -- "$1" auto "${@:3}"   # color del gato o de la silueta
                   setopt CATS      "${2:-}" S_GATO;     F_ICONO=1;    shift ;;
    --menu)        setopt MENUS     "${2:-}" S_MENU;     F_MENU=1;     shift ;;
    --botones)     setopt BOTONES   "${2:-}" S_BOTONES;  F_BOTONES=1;  shift ;;
    --barras)      setopt BARRAS    "${2:-}" S_BARRA;    F_BARRA=1;    shift ;;
    --buscador)    setopt BUSCADORES "${2:-}" S_BUSCADOR; F_BUSCADOR=1; shift ;;
    --lado)        setopt LADOS     "${2:-}" S_LADO;     F_WIDGETS=1;  shift ;;
    --orden)       set_order "${2:-}"; F_WIDGETS=1; shift ;;
    --tipografia)  setopt FUENTES   "${2:-}" S_FUENTE;   F_FUENTE=1;   shift ;;
    --tipografia-terminal) setopt TERMFONTS "${2:-}" S_FUENTE_TERM; F_TERMINAL=1; shift ;;
    --prompt)      setopt PROMPTS   "${2:-}" S_PROMPT;   F_TERMINAL=1; shift ;;
    --resumen)     setopt RESUMENES "${2:-}" S_RESUMEN;  F_TERMINAL=1; shift ;;
    --entornos)    setopt ENTORNOS  "${2:-}" S_ENTORNOS; F_ENTORNOS=1; shift ;;
    --tema)        setopt TEMAS     "${2:-}" S_TEMA;     F_TEMA=1;     shift ;;
    --bordes)      set_bordes "${2:-}"; F_BORDES=1; shift ;;
    --instalar-efecto) INSTALAR_EFECTO=1 ;;
    --arcoiris)    setopt ARCOIRIS  "${2:-}" S_ARCOIRIS; F_BORDES=1; shift ;;
    --parpadeo)    setopt PARPADEOS "${2:-}" S_PARPADEO; F_BORDES=1; shift ;;
    --reconstruir-efecto) ACTION=reconstruir ;;
    --si|-y)       YES=1 ;;
    -h|--help)     show_help; exit 0 ;;
    *) msg "Opción desconocida: $1  (usa --help)"; exit 1 ;;
  esac
  shift
done

if [[ -z "$ACTION" ]]; then
  if [[ -n "${F_MODO:-}${F_TONO:-}${F_ACENTO:-}${F_FONDO:-}${F_CARPETAS:-}${F_DOLPHIN:-}${F_ICONO:-}${F_ANIM:-}${F_WIDGETS:-}${F_SONIDOS:-}${F_MENU:-}${F_BOTONES:-}${F_BARRA:-}${F_BUSCADOR:-}${F_ENTORNOS:-}${F_FUENTE:-}${F_CURSOR:-}${F_TERMINAL:-}${F_TEMA:-}${F_BORDES:-}" ]]; then
    if [[ -f "$STATE" ]]; then ACTION=reconfig; else ACTION=install; fi
    INTERACTIVE=0
  elif [[ $YES -eq 1 ]]; then
    ACTION=install; INTERACTIVE=0          # --si solo: instala con los valores recomendados
  elif [[ $INTERACTIVE -eq 1 ]]; then
    ACTION=menu
  else
    show_help; exit 0
  fi
fi

case "$ACTION" in
  menu)     need_plasma; main_menu ;;
  install)  need_plasma; flow_install ;;
  reconfig) need_plasma; flow_reconfig ;;
  restore)  do_restore ;;
  factory)  do_factory ;;
  reconstruir) reconstruir_efecto ;;
esac
