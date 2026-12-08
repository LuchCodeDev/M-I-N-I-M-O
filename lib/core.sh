#@ lib/core.sh — Utilidades básicas: mensajes, kwriteconfig, colores ANSI
B=$'\033[1m'; DIM=$'\033[2m'; R=$'\033[0m'
msg()   { printf '%s\n' "$(T "$1")"; }
say()   { printf '\n%s✦ %s%s\n' "$B" "$(T "$*")" "$R"; }
warn()  { printf '\033[0;33m  ! %s\033[0m\n' "$(T "$*")"; }
kw()    { kwriteconfig6 --file "$1" --group "$2" --key "$3" "$4"; }
kdel()  { kwriteconfig6 --file "$1" --group "$2" --key "$3" --delete 2>/dev/null || true; }
kr()    { kreadconfig6 --file "$1" --group "$2" --key "$3" 2>/dev/null || true; }
fetch() { curl -fsSL "$1" -o "$2" 2>/dev/null || wget -qO "$2" "$1" 2>/dev/null; }
field() { cut -d'|' -f"$2" <<<"$1"; }
swatch() { local r g b; IFS=, read -r r g b <<<"$1"; printf '\033[48;2;%s;%s;%sm      \033[0m' "$r" "$g" "$b"; }
swatch_mini() { local r g b; IFS=, read -r r g b <<<"$1"; printf '\033[48;2;%s;%s;%sm  \033[0m' "$r" "$g" "$b"; }
fgc()    { local r g b; IFS=, read -r r g b <<<"$1"; printf '\033[1;38;2;%s;%s;%sm' "$r" "$g" "$b"; }
hex2rgb() { local h=${1#\#}; printf '%d,%d,%d' "0x${h:0:2}" "0x${h:2:2}" "0x${h:4:2}"; }
ancho()  { local LC_ALL=C s="$1"; s=${s//[$'\x80'-$'\xbf']/}; echo "${#s}"; }   # caracteres, con o sin locale UTF-8
pad()    { local s="$1" n=$2 w; w=$(ancho "$1"); printf '%s%*s' "$s" $(( n - w > 1 ? n - w : 1 )) ""; }

