#@ lib/env.sh — Comprobaciones del entorno y control de plasmashell/KWin
# --- Comprobaciones -------------------------------------------------------------
if [[ $EUID -eq 0 ]]; then msg "Ejecútalo como tu usuario, no como root."; exit 1; fi
if [[ -z "${HOME:-}" || "$HOME" == "/" || ! -d "$HOME" || ! -w "$HOME" ]]; then
  msg "Tu carpeta personal (HOME) no es válida; no se cambió nada."; exit 1
fi
# Una sola ejecución a la vez. El bloqueo vive en el descriptor 9: todo programa que Minimo deje
# corriendo en segundo plano (Dolphin precargado, plasmashell…) debe lanzarse con 9>&-, o
# heredaría el bloqueo y Minimo no volvería a abrir hasta cerrar sesión.
mkdir -p "$HOME/.cache"
if command -v flock >/dev/null; then
  exec 9>"$HOME/.cache/minimo.lock"
  flock -n 9 || { msg "Minimo ya se está ejecutando en otra ventana."; exit 1; }
fi
# Carpeta temporal propia, se borra siempre al salir
TMPROOT=$(mktemp -d "${TMPDIR:-/tmp}/minimo.XXXXXX")
# Si Minimo se corta a mitad (Ctrl-C, un error, la ventana cerrada): Plasma vuelve a arrancar si se había
# detenido, y se explica cómo seguir. La copia de tu configuración ya está hecha antes del primer cambio.
SHELL_PARADO=0; KGA_PARADO=0; APLICANDO=""; FABRICA_BK=""
al_salir() {
  if [[ $KGA_PARADO -eq 1 ]]; then systemctl --user start plasma-kglobalaccel 2>/dev/null || true; fi
  if [[ $SHELL_PARADO -eq 1 ]]; then shell_start; fi
  if [[ -n "$APLICANDO" ]]; then
    if [[ "$APLICANDO" == fabrica ]]; then
      printf "$(T '\n  Restablecer se detuvo a mitad. Lo que ya se movió está en: %s\n')" "$FABRICA_BK" >&2
      printf "$(T '  Para volver atrás: %s y cierra sesión.\n')" "cp -a \"$FABRICA_BK/.\" ~/" >&2
    elif [[ "$APLICANDO" == restaurar ]]; then
      printf "$(T '\n  Minimo se detuvo antes de terminar de restaurar. Vuelve a ejecutar: %s\n')" "bash minimo.sh --restaurar" >&2
    else
      printf "$(T '\n  Minimo se detuvo a mitad (en «%s»). Tu configuración de antes está guardada:\n')" "$APLICANDO" >&2
      printf "$(T '  vuelve a ejecutar Minimo para terminar, o recupérala con: %s\n')" "bash minimo.sh --restaurar" >&2
    fi
  fi
  rm -rf -- "$TMPROOT"
}
trap al_salir EXIT
trap 'exit 130' INT TERM HUP
for c in kwriteconfig6 kreadconfig6; do
  command -v "$c" >/dev/null || { msg "Necesitas KDE Plasma 6 (falta $c)."; exit 1; }
done
QDBUS=""
for q in qdbus6 qdbus-qt6 qdbus; do if command -v "$q" >/dev/null; then QDBUS="$q"; break; fi; done
[[ -n "$QDBUS" ]] || { msg "Falta qdbus (paquete qt6-tools / qdbus-qt6)."; exit 1; }

shell_stop()  { SHELL_PARADO=1; systemctl --user stop plasma-plasmashell 2>/dev/null || kquitapp6 plasmashell 2>/dev/null || true; sleep 2; }
shell_start() { systemctl --user start plasma-plasmashell 2>/dev/null || { (kstart plasmashell >/dev/null 2>&1 9>&- &); }; SHELL_PARADO=0; sleep 2; }
restart_shell() {
  "$QDBUS" org.kde.KWin /KWin reconfigure 2>/dev/null || true
  systemctl --user restart plasma-plasmashell 2>/dev/null \
    || { kquitapp6 plasmashell 2>/dev/null || true; sleep 1; (kstart plasmashell >/dev/null 2>&1 9>&- &); }
  return 0
}
PLASMA_OUT=""
plasma_js() {
  PLASMA_OUT=""
  if ! PLASMA_OUT=$("$QDBUS" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$1" 2>/dev/null); then
    PLASMA_OUT=""
    warn "Plasma no aceptó el cambio de escritorio/panel; cierra sesión, vuelve a entrar y ejecuta Reconfigurar."
  fi
  return 0
}
need_plasma() {  # instalar/reconfigurar solo dentro de una sesión de Plasma 6
  if ! "$QDBUS" org.kde.plasmashell /PlasmaShell >/dev/null 2>&1; then
    msg "  No encuentro Plasma en ejecución. Ejecuta Minimo desde tu sesión de KDE Plasma (no por SSH ni desde otro escritorio)."
    msg "  No se cambió nada."; exit 1
  fi
  local v; v=$(plasmashell --version 2>/dev/null | grep -oE '[0-9]+' | head -n1 || true)
  if [[ -n "$v" && "$v" -lt 6 ]]; then msg "  Minimo necesita Plasma 6 (tienes Plasma $v). No se cambió nada."; exit 1; fi
  return 0
}

