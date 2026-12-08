#!/usr/bin/env bash
# Genera dist/minimo.sh: un solo archivo con todo lib/ y assets/ incrustado,
# listo para distribuir (bash minimo.sh, o descargarlo y ejecutarlo).
#
#   ./build.sh                 → dist/minimo.sh
#   ./build.sh ruta/salida.sh  → otra ruta
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
out=${1:-"$root/dist/minimo.sh"}
marker='# >>> desarrollo'

die() { printf 'build: %s\n' "$*" >&2; exit 1; }

grep -q "^$marker" "$root/minimo.sh" || die "minimo.sh no tiene la marca «$marker»"

gen_payload() {
  local name rel file
  # shellcheck disable=SC2016  # $1 debe quedar literal en el código generado
  printf '%s\n' 'payload() {' '  case "$1" in'
  while IFS=$'\t' read -r name rel; do
    [[ -n "$name" ]] || continue
    file="$root/assets/$rel"
    [[ -f "$file" ]] || die "falta assets/$rel ($name)"
    printf '    %s)\n' "$name"
    if [[ "$rel" == *.png ]]; then   # binarios: en base64 (el heredoc solo admite texto)
      printf '%s\n' "base64 -d <<'MINIMO_EOF'"
      base64 -w 76 -- "$file"
      printf '%s\n' 'MINIMO_EOF' '    ;;'
      continue
    fi
    [[ -z "$(tail -c1 "$file")" ]] || die "assets/$rel debe terminar en salto de línea"
    ! grep -qx 'MINIMO_EOF' "$file" || die "assets/$rel contiene la línea MINIMO_EOF"
    printf '%s\n' "cat <<'MINIMO_EOF'"
    cat -- "$file"
    printf '%s\n' 'MINIMO_EOF' '    ;;'
  done < "$root/assets/MANIFEST"
  printf '%s\n' '  esac' '}'
}

strip_preamble() { awk 'body || !/^#@/ { body = 1; print }' "$1"; }

tmp=$(mktemp)
trap 'rm -f -- "$tmp"' EXIT
{
  sed "/^$marker/,\$d" "$root/minimo.sh"
  while IFS= read -r lib; do
    [[ -n "$lib" ]] || continue
    if [[ "$lib" == @payload ]]; then
      gen_payload
    else
      [[ -f "$root/$lib" ]] || die "falta $lib (listado en lib/ORDER)"
      strip_preamble "$root/$lib"
    fi
  done < "$root/lib/ORDER"
} > "$tmp"

bash -n "$tmp" || die "el archivo generado tiene errores de sintaxis"
mkdir -p "$(dirname -- "$out")"
mv -- "$tmp" "$out"
trap - EXIT
chmod +x "$out"
printf 'build: %s (%s líneas)\n' "$out" "$(wc -l < "$out")"
