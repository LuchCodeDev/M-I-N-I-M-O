#@ lib/apply/iconos.sh — Paquetes de íconos: Papirus, Colloid, Tela Circle y Kora, con el color de carpetas
# Papirus sigue como siempre (papirus-folders, en files.sh). Los otros tres se descargan una sola vez a
# ~/.cache/minimo/iconos/ y se instalan en ~/.local/share/icons con nombres de Minimo (MinimoColloid…,
# MinimoTela…, MinimoKora), así «Volver a como estaba» los quita. Nunca con contraseña.
#  - Colloid y Tela Circle: los instala su propio install.sh, siempre con -d ~/.local/share/icons y -n.
#    «Del color de acento» deja las carpetas que siguen el esquema de colores de KDE (el acento, también
#    el Automático, al momento). Un color fijo se aplica exacto, con el mismo mecanismo de cada pack.
#  - Kora: sus carpetas son azules fijas; Minimo las recolorea desde la copia original (carpetas.py).
ICONOS_CACHE="$HOME/.cache/minimo/iconos"
ICONOS_PACKS=(colloid tela kora)        # los que se descargan

iconos_repo() {  # pack → «usuario/repositorio rama»
  case "$1" in
    colloid) echo "vinceliuice/Colloid-icon-theme main" ;;
    tela)    echo "vinceliuice/Tela-circle-icon-theme master" ;;
    kora)    echo "bikass/kora master" ;;
  esac
}
iconos_partes() {  # pack → lo único que se guarda del repositorio
  case "$1" in
    colloid) printf '%s\n' '*/install.sh' '*/src/*' '*/links/*' '*/notint/*' '*/dark/*' ;;
    tela)    printf '%s\n' '*/install.sh' '*/src/*' '*/links/*' ;;
    kora)    printf '%s\n' '*/kora/*' ;;
  esac
}
iconos_completo() {  # carpeta pack → 0 si tiene lo necesario
  case "$2" in
    colloid) [[ -f "$1/install.sh" && -d "$1/src/places/scalable" && -d "$1/notint" ]] ;;
    tela)    [[ -f "$1/install.sh" && -d "$1/src/scalable/places-normal" ]] ;;
    kora)    [[ -f "$1/kora/index.theme" && -d "$1/kora/places/scalable" ]] ;;
    *)       return 1 ;;
  esac
}
iconos_limpiar_enlaces() {  # solo quedan los enlaces que apuntan dentro del propio pack
  local d=$1 l t
  find "$d" -type l -lname '/*' -delete 2>/dev/null || true
  while IFS= read -r -d '' l; do
    t=$(realpath -m -- "$l" 2>/dev/null) || t=""
    [[ "$t" == "$d"/* ]] || rm -f -- "$l"
  done < <(find "$d" -type l -lname '*..*' -print0 2>/dev/null)
  return 0
}
iconos_fuente() {  # pack → carpeta con su copia original (se baja una vez); vacío si no se pudo
  local p=$1 dir="$ICONOS_CACHE/$1" tmp repo rama pat=()
  if [[ -f "$dir/.minimo-ok" ]] && iconos_completo "$dir" "$p"; then echo "$dir"; return 0; fi
  read -r repo rama <<<"$(iconos_repo "$p")"
  say "Descargando los íconos $(name_of ICON_PACKS "$p") (una sola vez)" >&2
  mkdir -p "$ICONOS_CACHE"
  tmp=$(mktemp -d "$ICONOS_CACHE/.$p.XXXXXX")
  if fetch "https://codeload.github.com/$repo/tar.gz/refs/heads/$rama" "$tmp/p.tgz"; then
    mkdir -p "$tmp/src"
    mapfile -t pat < <(iconos_partes "$p")
    tar -xzf "$tmp/p.tgz" -C "$tmp/src" --strip-components=1 --wildcards "${pat[@]}" 2>/dev/null || true
  fi
  if iconos_completo "$tmp/src" "$p"; then
    iconos_limpiar_enlaces "$tmp/src"
    rm -rf -- "$dir"; mv -- "$tmp/src" "$dir"; touch "$dir/.minimo-ok"
    echo "$dir"
  fi
  rm -rf -- "$tmp"
  return 0
}

carpeta_hex() {  # → color fijo de las carpetas (#rrggbb); vacío = «original» o el que sigue al esquema
  local k=$S_CARPETAS
  case "$k" in
    original|actual) return 0 ;;
    acento)
      if [[ "$AUTO" == true ]]; then   # automático: el color del fondo, como Papirus
        case "$WALL_KEY" in
          azul|verde|morado|amarillo|naranja|rojo|cian|gris) k=$WALL_KEY ;; *) k=grisazul ;;
        esac
      else
        echo "${ACCHEX,,}"; return 0
      fi ;;
  esac
  rgb2hex "$(field "$(row_of FOLDERS "$k")" 4)"
}
iconos_nombre() {  # → nombre del tema de íconos que Minimo usa ahora (en kdeglobals [Icons] Theme)
  local h
  case "$S_ICONOS" in
    colloid) if [[ "$S_MODO" == claro ]]; then echo MinimoColloid-Light; else echo MinimoColloid-Dark; fi ;;
    tela)    h=$(tela_color); [[ "$h" == standard ]] && h="" || h="-$h"
             if [[ "$S_MODO" == claro ]]; then echo "MinimoTela$h-light"; else echo "MinimoTela$h-dark"; fi ;;
    kora)    echo MinimoKora ;;
    *)       echo "$ICON_THEME" ;;
  esac
}
tela_color() {  # standard (sigue al acento de KDE) o el color en hexadecimal, sin #
  local h
  if [[ "$S_CARPETAS" == acento ]]; then echo standard; return 0; fi
  h=$(carpeta_hex); [[ -n "$h" ]] || h="#5294e2"     # original: el azul de Tela, fijo
  h=${h#\#}; echo "${h,,}"
}
iconos_clave() {  # lo que define la instalación: si no cambió, no se vuelve a instalar
  case "$S_ICONOS" in
    colloid) if [[ "$S_CARPETAS" == acento ]]; then echo "colloid|tinte"; else echo "colloid|$(carpeta_hex)"; fi ;;
    tela)    echo "tela|$(tela_color)" ;;
    kora)    echo "kora|$(carpeta_hex)" ;;
  esac
}

iconos_archivos() {  # lo que Minimo instaló en ~/.local/share/icons (rutas desde $D), para restaurar
  local d
  for d in "$D/icons/"MinimoColloid* "$D/icons/"MinimoTela* "$D/icons/MinimoKora"; do
    [[ -e "$d" || -L "$d" ]] && echo "${d#"$D"/}"
  done
  return 0
}
iconos_quitar() {  # borra los paquetes instalados por Minimo (la copia descargada queda en la caché)
  local d
  for d in "$D/icons/"MinimoColloid* "$D/icons/"MinimoTela* "$D/icons/MinimoKora"; do
    [[ -e "$d" || -L "$d" ]] && rm -rf -- "$d"
  done
  rm -f "$ICONOS_CACHE/instalado" "$HOME/.cache/icon-cache.kcache"
  return 0
}

iconos_instalar() {  # instala el pack elegido con su variante y su color; 1 si no se pudo
  local p=$S_ICONOS src clave hex shim="" t
  src=$(iconos_fuente "$p")
  [[ -n "$src" ]] || return 1
  clave=$(iconos_clave)
  if [[ "$(cat "$ICONOS_CACHE/instalado" 2>/dev/null)" == "$clave" && -d "$D/icons/$(iconos_nombre)" ]]; then
    return 0                                     # ya está así: nada que reinstalar
  fi
  iconos_quitar
  mkdir -p "$D/icons"
  if ! command -v gtk-update-icon-cache >/dev/null; then   # install.sh de Colloid se detiene si falta
    shim="$TMPROOT/sin-gtk"; mkdir -p "$shim"; printf '#!/bin/sh\nexit 0\n' > "$shim/gtk-update-icon-cache"
    chmod +x "$shim/gtk-update-icon-cache"
  fi
  case "$p" in
    colloid)
      if [[ "$S_CARPETAS" == acento ]]; then
        PATH="${shim:+$shim:}$PATH" bash "$src/install.sh" -d "$D/icons" -n MinimoColloid </dev/null >/dev/null 2>&1 || true
      else
        PATH="${shim:+$shim:}$PATH" bash "$src/install.sh" -d "$D/icons" -n MinimoColloid --notint </dev/null >/dev/null 2>&1 || true
        hex=$(carpeta_hex)                       # como hace Colloid con sus colores: #60c0f0 → el elegido
        if [[ -n "$hex" ]]; then
          for t in MinimoColloid-Light MinimoColloid-Dark; do
            [[ -d "$D/icons/$t/places/scalable" ]] && find "$D/icons/$t/places/scalable" -maxdepth 1 -type f -name '*.svg' \
              -exec sed -i "s/#60c0f0/$hex/g" {} + 2>/dev/null
          done
        fi
      fi ;;
    tela)
      PATH="${shim:+$shim:}$PATH" bash "$src/install.sh" -d "$D/icons" -n MinimoTela "$(tela_color)" </dev/null >/dev/null 2>&1 || true ;;
    kora)
      cp -a "$src/kora" "$D/icons/MinimoKora"
      sed -i 's/^Name=.*/Name=Minimo Kora/' "$D/icons/MinimoKora/index.theme"
      rm -f "$D/icons/MinimoKora/icon-theme.cache"
      hex=$(carpeta_hex)
      if [[ -n "$hex" ]]; then
        if command -v python3 >/dev/null; then
          [[ -f "$TMPROOT/carpetas.py" ]] || payload carpetas.py > "$TMPROOT/carpetas.py"
          python3 -I "$TMPROOT/carpetas.py" "$D/icons/MinimoKora" "$hex" >/dev/null 2>&1 \
            || warn "No se pudo cambiar el color de las carpetas de Kora; quedan las originales."
        else
          warn "Sin python3, Kora conserva el color original de sus carpetas."
        fi
      fi ;;
  esac
  [[ -d "$D/icons/$(iconos_nombre)" ]] || { iconos_quitar; return 1; }
  if command -v gtk-update-icon-cache >/dev/null; then
    for t in "$D/icons/"Minimo{Colloid,Tela,Kora}*; do [[ -d "$t" ]] && gtk-update-icon-cache -q -f "$t" >/dev/null 2>&1; done
  fi
  echo "$clave" > "$ICONOS_CACHE/instalado"
  return 0
}

iconos_preparar() {  # antes de instalar: baja el pack elegido; si no se puede, Papirus
  [[ " ${ICONOS_PACKS[*]} " == *" $S_ICONOS "* ]] || return 0   # Papirus o «mantener»: nada que bajar
  if [[ -z "$(iconos_fuente "$S_ICONOS")" ]]; then
    warn "No se pudieron descargar los íconos $(name_of ICON_PACKS "$S_ICONOS"); se usará Papirus."
    S_ICONOS=papirus
  fi
  return 0
}

apply_iconos() {  # Colloid, Tela Circle o Kora con su color de carpetas (Papirus: apply_folders)
  say "Íconos y carpetas · $(carpetas_text)"
  if iconos_instalar; then
    ICON_THEME=$(iconos_nombre)
  else
    warn "No se pudieron instalar los íconos $(name_of ICON_PACKS "$S_ICONOS"); se usará Papirus."
    S_ICONOS=papirus
    apply_downloads_papirus
    apply_folders
  fi
  rm -f "$HOME/.cache/icon-cache.kcache"
  return 0
}
