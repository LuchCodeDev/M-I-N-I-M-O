#@ lib/apply/tema.sh — Tema del escritorio: estilo de Plasma y decoración de ventanas de Orchis, Graphite o Gently
# Solo se toman el estilo de Plasma (barra, menús, avisos) y la decoración de las ventanas. Los colores,
# iconos, tipografías, fondo y Konsole siguen siendo los de Minimo: no se instala el esquema de colores,
# Kvantum, SDDM, pantalla de inicio, iconos ni fondos del tema. Todo se instala con nombres propios de
# Minimo (minimo-<tema>, Minimo<Tema>) para que «Volver a como estaba» lo quite sin tocar nada tuyo.
TEMA_CACHE="$HOME/.cache/minimo/temas"
TEMA_KEYS=(orchis graphite gently)

tema_repo() {  # tema → «dueño/repositorio»
  case "$1" in
    orchis)   echo vinceliuice/Orchis-kde ;;
    graphite) echo vinceliuice/Graphite-kde-theme ;;
    gently)   echo L4ki/Gently-Color-Plasma-Themes ;;
  esac
}

tema_rutas() {  # tema modo → «estilo|capa encima|iconos del estilo|decoración» (rutas dentro del repositorio)
  case "$1:$2" in
    orchis:claro)    echo "plasma/desktoptheme/Orchis||plasma/desktoptheme/icons|aurorae/Orchis" ;;
    orchis:oscuro)   echo "plasma/desktoptheme/Orchis-dark||plasma/desktoptheme/icons|aurorae/Orchis-dark" ;;
    # Graphite se instala como su install.sh: la base «Graphite» y encima la variante clara u oscura
    graphite:claro)  echo "plasma/desktoptheme/Graphite|plasma/desktoptheme/Graphite-light||aurorae/Graphite-light-round" ;;
    graphite:oscuro) echo "plasma/desktoptheme/Graphite|plasma/desktoptheme/Graphite-dark||aurorae/Graphite-dark-round" ;;
    gently:claro)    echo "Gently-Color Plasma Theme/Gently-Color-Plasma|||Gently-Color Window Decorations/Gently-Light-Color-Aurorae-6" ;;
    gently:oscuro)   echo "Gently-Color Plasma Theme/Gently-Color-Plasma|||Gently-Color Window Decorations/Gently-Dark-Color-Aurorae-6" ;;
  esac
}

tema_colores() {  # tema modo → «fondos|acento|barra de título activa|inactiva»: los colores fijos del tema
  # que Minimo cambia por los suyos (el resto del tema ya usa el esquema de colores). Revisados a mano
  # en cada variante: fondos de barra, menús y avisos; detalles azules que hacen de acento; barra de título.
  local og="#4285f4,#1a73e8,#8ab4f8"                         # el azul de Orchis
  case "$1:$2" in
    orchis:claro)  echo "#ffffff,#f5f5f5|$og|#ffffff|#ececec" ;;
    orchis:oscuro) echo "#000000,#1a1a1a,#282828,#303030,#333333|$og|#212121|#1c1c1c" ;;
    graphite:*)    echo "|||" ;;                                # ya usa las clases del esquema de colores
    gently:*)      echo "#58628e,#1d212f,#191c29,#20212b,#24273a,#262d40,#2e363c|#556fa6,#4a90d9,#1a9fe5,#0077be,#3daee9|#262d40,#24273a|#262d40,#24273a" ;;
  esac
}

rgb2hex() { local r g b; IFS=, read -r r g b <<<"${1// /}"; printf '#%02x%02x%02x' "$r" "$g" "$b"; }
scheme_hex() {  # grupo clave → color del esquema de Minimo ya generado (con el tono), en #rrggbb
  local v; v=$(ini_get "$D/color-schemes/$SCHEME.colors" "Colors:$1" "$2")
  [[ "$v" =~ ^[0-9]+,[0-9]+,[0-9]+ ]] && rgb2hex "$v"
  return 0
}

tema_recolorear() {  # plasma|aurorae carpeta tema → los colores del tema pasan a ser los de Minimo
  local modo=$1 dir=$2 fondo acento activa inactiva win view estilos
  if ! command -v python3 >/dev/null; then
    [[ -n "${TEMA_SIN_PY:-}" ]] || warn "Sin python3, el tema conserva algunos de sus colores; instálalo y vuelve a Reconfigurar."
    TEMA_SIN_PY=1; return 0
  fi
  IFS='|' read -r fondo acento activa inactiva <<<"$(tema_colores "$3" "$S_MODO")"
  win=$(scheme_hex Window BackgroundNormal); view=$(scheme_hex View BackgroundNormal)
  estilos="Background=${win:-$TB},Highlight=$ACCHEX"
  if [[ "$modo" == aurorae ]]; then
    # el contorno y el «hover» de la barra quedan en una línea suave del tono, no en el acento
    estilos="Background=$TB,Text=$INK,Highlight=$CI,ButtonFocus=$CI,ButtonHover=$CI,ViewFocus=$CI"
    estilos+=",ViewHover=$CI,ViewBackground=${view:-$TB},ViewText=$INK,ButtonText=$INK,ButtonBackground=$TB"
  fi
  [[ -f "$TMPROOT/recolor.py" ]] || payload recolor.py > "$TMPROOT/recolor.py"
  python3 -I "$TMPROOT/recolor.py" "$modo" "$dir" --fondo "$fondo" --acento "$acento" --activa "$activa" \
    --inactiva "$inactiva" --titulo "$TB" --titulo-inactivo "$TBI" --texto "$TXT_RGB" --texto-inactivo "$TXTI_RGB" \
    --estilos "$estilos" >/dev/null 2>&1 || warn "No se pudieron ajustar todos los colores del tema."
  return 0
}

tema_estilo_id() { echo "minimo-$1"; }                      # estilo de Plasma instalado por Minimo
tema_deco_id() {                                            # decoración: una por modo, así KWin la recarga
  local n="Minimo${1^}"; [[ "$2" == oscuro ]] && n+="-oscuro"; echo "$n"
}
tema_archivos() {  # rutas (dentro de ~/.local/share) de todo lo que Minimo puede instalar de los temas
  local t
  for t in "${TEMA_KEYS[@]}"; do
    printf '%s\n' "plasma/desktoptheme/$(tema_estilo_id "$t")" "aurorae/themes/$(tema_deco_id "$t" claro)" \
      "aurorae/themes/$(tema_deco_id "$t" oscuro)"
  done
}

tema_completo() {  # carpeta tema → 0 si tiene todo lo necesario para los dos modos
  local m estilo capa iconos deco
  for m in claro oscuro; do
    IFS='|' read -r estilo capa iconos deco <<<"$(tema_rutas "$2" "$m")"
    [[ -d "$1/$estilo" && -d "$1/$deco" ]] || return 1
    [[ -z "$capa" || -d "$1/$capa" ]] || return 1
    [[ -z "$iconos" || -d "$1/$iconos" ]] || return 1
  done
  return 0
}

tema_descargar() {  # tema destino → baja solo las carpetas del estilo y la decoración (sin contraseña)
  local t=$1 dest=$2 repo tgz
  repo=$(tema_repo "$t")
  mkdir -p "$dest"
  if [[ "$t" == gently ]]; then
    # el repositorio completo pesa unos 230 MB por los iconos: con git se bajan solo dos carpetas
    if command -v git >/dev/null; then
      # sin preguntas de usuario/contraseña; se corta si la descarga se queda casi parada un minuto
      local -x GIT_TERMINAL_PROMPT=0 GIT_HTTP_LOW_SPEED_LIMIT=1000 GIT_HTTP_LOW_SPEED_TIME=60
      if git clone -q --depth 1 --filter=blob:none --sparse -b main \
           "https://github.com/$repo.git" "$dest/git" </dev/null >/dev/null 2>&1 \
         && git -C "$dest/git" sparse-checkout set \
           "Gently-Color Plasma Theme" "Gently-Color Window Decorations" </dev/null >/dev/null 2>&1; then
        rm -rf -- "$dest/git/.git"
        mv -- "$dest/git"/* "$dest/" 2>/dev/null || true
        rm -rf -- "$dest/git"
        return 0
      fi
      rm -rf -- "$dest/git"
    fi
    warn "Sin git, Gently Color se descarga completo (unos 230 MB, solo esta vez)."
  fi
  tgz="$dest.tgz"
  fetch "https://codeload.github.com/$repo/tar.gz/refs/heads/main" "$tgz" || { rm -f "$tgz"; return 1; }
  if [[ "$t" == gently ]]; then
    tar -xzf "$tgz" -C "$dest" --strip-components=1 --wildcards \
      '*/Gently-Color Plasma Theme/*' '*/Gently-Color Window Decorations/*' 2>/dev/null || true
  else
    tar -xzf "$tgz" -C "$dest" --strip-components=1 --wildcards '*/plasma/desktoptheme/*' '*/aurorae/*' 2>/dev/null || true
  fi
  rm -f "$tgz"
  return 0
}

tema_fuente() {  # tema → carpeta con sus archivos (se descarga una vez y queda en ~/.cache); vacío si no se pudo
  local t=$1 dir="$TEMA_CACHE/$1" tmp
  if [[ -f "$dir/.minimo-ok" ]] && tema_completo "$dir" "$t"; then echo "$dir"; return 0; fi
  say "Descargando el tema $(name_of TEMAS "$t") (una sola vez)" >&2
  mkdir -p "$TEMA_CACHE"
  tmp=$(mktemp -d "$TEMA_CACHE/.$t.XXXXXX")
  tema_descargar "$t" "$tmp/src" >&2 || true
  if tema_completo "$tmp/src" "$t"; then
    find "$tmp/src" -type l -delete 2>/dev/null || true      # nada que apunte fuera de la carpeta
    rm -rf -- "$dir"; mv -- "$tmp/src" "$dir"; touch "$dir/.minimo-ok"
    rm -rf -- "$tmp"
    echo "$dir"
  else
    rm -rf -- "$tmp"
  fi
  return 0
}

tema_renombrar() {  # carpeta id nombre → el paquete pasa a llamarse como Minimo lo instala
  local dir=$1 id=$2 nombre=$3 f
  f="$dir/metadata.desktop"
  if [[ -f "$f" ]]; then
    awk -v id="$id" -v nm="$nombre" '
      /^\[/ { g = $0 }
      g == "[Desktop Entry]" && /^Name(\[[^]]*\])?=/ { if ($0 ~ /^Name=/) print "Name=" nm; next }
      g == "[Desktop Entry]" && /^X-KDE-PluginInfo-Name=/ { print "X-KDE-PluginInfo-Name=" id; next }
      { print }' "$f" > "$f.minimo" && mv -- "$f.minimo" "$f"
  fi
  f="$dir/metadata.json"
  if [[ -f "$f" ]]; then   # «Name» de los autores no se toca, solo el del paquete
    awk -v id="$id" -v nm="$nombre" '
      /"Authors"[[:space:]]*:/ { aut = 1 }
      aut && /\]/ { aut = 0; print; next }
      !aut && /^[[:space:]]*"Id"[[:space:]]*:/   { sub(/"Id"[[:space:]]*:[[:space:]]*"[^"]*"/, "\"Id\": \"" id "\"") }
      !aut && /^[[:space:]]*"Name"[[:space:]]*:/ { sub(/"Name"[[:space:]]*:[[:space:]]*"[^"]*"/, "\"Name\": \"" nm "\"") }
      { print }' "$f" > "$f.minimo" && mv -- "$f.minimo" "$f"
  fi
  return 0
}

tema_quitar() {  # borra los estilos y decoraciones de temas que Minimo instaló
  local r
  while IFS= read -r r; do rm -rf -- "${D:?}/$r"; done < <(tema_archivos)
  rm -f "$HOME/.cache/plasma_theme_minimo-"* "$HOME/.cache/plasma-svgelements-minimo-"* "$HOME/.cache/ksvg-elements"* 2>/dev/null || true
  return 0
}

apply_tema() {  # instala el estilo de Plasma y la decoración del tema elegido, en su variante clara u oscura
  PLASMA_STYLE=minimo; TEMA_DECO=""
  tema_quitar
  [[ "$S_TEMA" != minimo ]] || return 0
  local t=$S_TEMA nm src estilo capa iconos deco S A
  nm=$(name_of TEMAS "$t")
  say "Tema del escritorio · $nm"
  src=$(tema_fuente "$t")
  if [[ -z "$src" ]]; then
    warn "No se pudo descargar el tema $nm; se mantiene el de Minimo."
    S_TEMA=minimo; return 0
  fi
  IFS='|' read -r estilo capa iconos deco <<<"$(tema_rutas "$t" "$S_MODO")"

  # estilo de Plasma: sin su archivo «colors», la barra y los menús siguen tu modo, tono y acento
  S="$D/plasma/desktoptheme/$(tema_estilo_id "$t")"
  mkdir -p "$S"
  cp -R -- "$src/$estilo/." "$S/"
  [[ -z "$capa" ]] || cp -R -- "$src/$capa/." "$S/"
  [[ -z "$iconos" ]] || { mkdir -p "$S/icons"; cp -R -- "$src/$iconos/." "$S/icons/"; }
  rm -f -- "$S/colors"
  tema_renombrar "$S" "$(tema_estilo_id "$t")" "Minimo · $nm"
  tema_recolorear plasma "$S" "$t"          # fondos y acento con tu modo, tono y acento
  PLASMA_STYLE=$(tema_estilo_id "$t")

  # decoración de ventanas (Aurorae): carpeta, archivo <nombre>rc y metadatos con el nombre de Minimo
  TEMA_DECO=$(tema_deco_id "$t" "$S_MODO")
  A="$D/aurorae/themes/$TEMA_DECO"
  mkdir -p "$A"
  cp -R -- "$src/$deco/." "$A/"
  if [[ -f "$A/${deco##*/}rc" ]]; then mv -- "$A/${deco##*/}rc" "$A/${TEMA_DECO}rc"; fi
  tema_renombrar "$A" "$TEMA_DECO" "Minimo · $nm"
  tema_recolorear aurorae "$A" "$t"         # barra de título y su texto con los colores de Minimo
  return 0
}
