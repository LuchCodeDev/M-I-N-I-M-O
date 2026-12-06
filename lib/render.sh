#@ lib/render.sh — Escritura de plantillas con sustitución de marcadores
# --- Archivos incrustados --------------------------------------------------------------
write_file() {
  mkdir -p "$(dirname "$1")"
  payload "$2" | sed -e "s/__ACCHEX__/$ACCHEX/g" -e "s/__ACCH__/$ACCH/g" -e "s/__ACCD__/$ACCD/g" \
    -e "s/__ACC__/$ACC/g" -e "s/__SELFG__/$SELFG/g" -e "s/__INK__/$INK/g" -e "s/__SOFT__/$SOFT/g" \
    -e "s/__VIG__/$VIG/g" -e "s/__AUTO__/$AUTO/g" -e "s/__GLOW__/$GLOW/g" -e "s/__GATO__/$GATO_HEX/g" \
    -e "s/__TBI__/$TBI/g" -e "s/__TB__/$TB/g" -e "s/__TXTI__/$TXTI_RGB/g" -e "s/__TXT__/$TXT_RGB/g" -e "s/__CI__/$CI/g" \
    -e "s/__L_MEM__/$L_MEM/g" -e "s/__L_DISK__/$L_DISK/g" -e "s/__L_PROC__/$L_PROC/g" -e "s/__L_UP__/$L_UP/g" -e "s/__L_IGPU__/$L_IGPU/g" \
    -e "s/__L_SLEEP__/$L_SLEEP/g" -e "s/__L_ENTD__/$L_ENTD/g" -e "s/__L_ENT__/$L_ENT/g" -e "s/__L_FXW__/$L_FXW/g" -e "s/__L_FXM__/$L_FXM/g" -e "s/__L_FXP__/$L_FXP/g" \
    -e "s/__LANG__/$UI/g" -e "s/__GLYPH__/#1d2129/g" -e "s/__C_CLOSE__/$C_CLOSE/g" -e "s/__C_MIN__/$C_MIN/g" -e "s/__C_MAX__/$C_MAX/g" -e "s/__C0__/${WC[0]}/g" -e "s/__C1__/${WC[1]}/g" -e "s/__C2__/${WC[2]}/g" \
    -e "s/__C3__/${WC[3]}/g" -e "s/__C4__/${WC[4]}/g" -e "s/__C5__/${WC[5]}/g" -e "s/__C6__/${WC[6]}/g" \
    -e "s/__C7__/${WC[7]}/g" -e "s/__C8__/${WC[8]}/g" -e "s/__C9__/${WC[9]}/g" > "$1"
}
