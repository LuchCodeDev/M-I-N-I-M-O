#!/usr/bin/env bash
# ============================================================================
#  MINIMO — tema minimalista para KDE Plasma 6
#
#  bash minimo.sh                  menú principal
#  bash minimo.sh --reconfigurar   cambiar solo algunas opciones
#  bash minimo.sh --restaurar      volver a tu configuración de antes de Minimo
#  bash minimo.sh --fabrica        restablecer KDE Plasma como recién instalado
#  Sin menú: --cursor actual --modo claro --tono azul --acento azul --fondo morado --carpetas acento
#            --dolphin kde --icono montana --animaciones minimo
#            --widgets reloj,cpu,ram,disco,procesos,encendido --sonidos cristal
#            --icono gato --gato negro --menu minimal --botones color
#            --barras dos --buscador minimal --lado derecha --orden ram,cpu
#            --tipografia minimo --tipografia-terminal mononoki --prompt minimo --resumen si
#            --entornos si --tema orchis --bordes tema --si
#
#  Código fuente: lib/ (lógica) y assets/ (plantillas). dist/minimo.sh lo genera build.sh.
# ============================================================================
# shellcheck disable=SC2059  # los formatos pasan por T() para traducirlos; conservan sus %s
set -euo pipefail

# >>> desarrollo: carga lib/ y assets/ desde esta carpeta (build.sh quita este bloque)
MINIMO_ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
payload() {  # nombre → contenido de la plantilla (en dist/minimo.sh va incrustado)
  local rel
  rel=$(awk -F'\t' -v n="$1" '$1 == n { print $2; exit }' "$MINIMO_ROOT/assets/MANIFEST")
  [[ -n "$rel" ]] || { printf 'minimo: recurso desconocido: %s\n' "$1" >&2; return 1; }
  cat -- "$MINIMO_ROOT/assets/$rel"
}
mapfile -t MINIMO_LIBS < "$MINIMO_ROOT/lib/ORDER"
for _lib in "${MINIMO_LIBS[@]}"; do
  [[ "$_lib" == @payload ]] && continue
  # shellcheck source=/dev/null
  source "$MINIMO_ROOT/$_lib"
done
