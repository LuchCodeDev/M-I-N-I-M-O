#@ lib/descargas.sh — Descargas fijadas: cada una a un commit o versión, con su huella sha256
# Nada se baja de una rama que pueda cambiar: cada archivo apunta a un commit (o a una versión publicada)
# y se comprueba su sha256 antes de usarlo. Si la huella no coincide, el archivo se borra y Minimo sigue
# como si la descarga hubiera fallado (tema de Minimo, Papirus, fuente del sistema…). Para actualizar
# una entrada: cambia el commit en la URL, baja el archivo y anota su `sha256sum`.
declare -A DESCARGAS=(
  # temas del escritorio (codeload: tar.gz de un commit)
  [orchis]="https://codeload.github.com/vinceliuice/Orchis-kde/tar.gz/b2a96919eee40264e79db402b915f926436100ad 915e1c53589f33a403ac7a72746d657f39ea3529aa80af8ab9ef4e7d2e79cdc5"
  [graphite]="https://codeload.github.com/vinceliuice/Graphite-kde-theme/tar.gz/5eb5020c327e133ff147cf1f47b5ab2807f11ae3 9a621e34b5c6526d2a74ad613d1e813d0124051c9613d894b292f017dd5570d0"
  [gently]="https://codeload.github.com/L4ki/Gently-Color-Plasma-Themes/tar.gz/562d69ac21e4f6898722d449bc50a5bfa4bc5e53 a99bb64f681dc9bb32d908c9c47ef1153f0f4360b04db229f5a7394d727e2a9f"
  # packs de íconos (Colloid y Tela Circle traen el install.sh que Minimo ejecuta: por eso, fijados)
  [colloid]="https://codeload.github.com/vinceliuice/Colloid-icon-theme/tar.gz/ceac6608ecd0e40025cbc2ebbd32bf0e0f4ebc6a 3f731f9f13b1c1403893561ff92adec7b3ab07c5495f55c78c111b07a10a296e"
  [tela]="https://codeload.github.com/vinceliuice/Tela-circle-icon-theme/tar.gz/ee3cf47bcb05c3d99a0860b54254d2ff3d1d2c69 2c7e54f707962091a1a762ecc2bd798635a4a83ccacea6db03359f41a7e7ff60"
  [kora]="https://codeload.github.com/bikass/kora/tar.gz/ff8ee3ce96b7a7a27fb9db8a2c872840bb05a96e c7c29b94976747cb076d442133d57788247fad594f936ff37e9c587cad42ccc9"
  [papirus]="https://codeload.github.com/PapirusDevelopmentTeam/papirus-icon-theme/tar.gz/626182cfe885b7eb2dbb7bcae5cde6d8d1048f2f 5f17a09b197d5b632156ee48de8fd0d540a13271e9fade3d89eec323ecdf80f7"
  [papirus-folders]="https://raw.githubusercontent.com/PapirusDevelopmentTeam/papirus-folders/0f838ee5679229e3a3e97e3b333c222c9e9615b4/papirus-folders b30a6848a00690302accffc050549218b0b114d3178b28bd3a16891817821b06"
  # tipografías
  [jost]="https://raw.githubusercontent.com/google/fonts/1179807583d55291a13604e30b6affd988d08bb4/ofl/jost/Jost%5Bwght%5D.ttf 6343b70971000b04c5d401c96ae08ce371086135e999d5e1e1413039c0213076"
  [mononoki]="https://github.com/madmalik/mononoki/releases/download/1.6/mononoki.zip 86549faebfd9231c3bd0942038cb1f717f5186729c9a54d0045e36b996c1a355"
  # fastfetch (binario oficial, versión fija)
  [fastfetch-amd64]="https://github.com/fastfetch-cli/fastfetch/releases/download/2.72.0/fastfetch-linux-amd64.tar.gz bb18afe171c65e12fed88ee0f5e5b26031412d6b9c21d6d65d6ebee15ef8e083"
  [fastfetch-aarch64]="https://github.com/fastfetch-cli/fastfetch/releases/download/2.72.0/fastfetch-linux-aarch64.tar.gz 18302635aea6e4cd91a6d82cda4da8f740c54daea37699a275dce5ccff952dd4"
)

sha256_de() {  # archivo → su sha256 (vacío si no hay con qué calcularlo)
  if command -v sha256sum >/dev/null; then sha256sum -- "$1" | cut -d' ' -f1
  elif command -v shasum >/dev/null; then shasum -a 256 -- "$1" | cut -d' ' -f1
  elif command -v python3 >/dev/null; then
    python3 -I -c 'import hashlib, sys; print(hashlib.sha256(open(sys.argv[1], "rb").read()).hexdigest())' "$1"
  fi
  return 0
}
descarga_url() { local u; read -r u _ <<<"${DESCARGAS[$1]}"; echo "$u"; }   # clave → URL fijada

descargar() {  # clave destino → baja el archivo fijado y comprueba su sha256; 1 si falla o no coincide
  local url sha got part="$2.part"
  read -r url sha <<<"${DESCARGAS[$1]:-}"
  [[ -n "$url" && "$sha" =~ ^[0-9a-f]{64}$ ]] || return 1
  rm -f -- "$part"
  if ! fetch "$url" "$part"; then rm -f -- "$part"; return 1; fi
  got=$(sha256_de "$part")
  if [[ "$got" != "$sha" ]]; then
    rm -f -- "$part"
    if [[ -z "$got" ]]; then warn "No hay sha256sum para comprobar la descarga; no se usa: $1"
    else warn "La descarga de «$1» no coincide con la huella esperada (sha256); no se usa."; fi
    return 1
  fi
  mv -f -- "$part" "$2"
}
