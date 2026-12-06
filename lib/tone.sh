#@ lib/tone.sh — Tono del tema: tiñe los fondos del esquema de colores con la paleta elegida
# El tono usa las mismas paletas que los fondos de pantalla (WPAL): se toma el matiz y la
# saturación de su color principal y se aplican a cada color de fondo conservando su luminosidad,
# así el contraste del tema claro u oscuro no cambia. «neutro» deja los colores tal cual.

# Programa awk compartido: rgb → hsl → rgb con el matiz H y la saturación S indicados.
TONE_AWK='
function max3(a,b,c){ return a>b ? (a>c?a:c) : (b>c?b:c) }
function min3(a,b,c){ return a<b ? (a<c?a:c) : (b<c?b:c) }
function lum(r,g,b){ return (max3(r,g,b)+min3(r,g,b))/2 }
function h2c(p,q,t){ if(t<0)t+=1; if(t>1)t-=1; if(t<1/6) return p+(q-p)*6*t; if(t<1/2) return q; if(t<2/3) return p+(q-p)*(2/3-t)*6; return p }
function hue(r,g,b,   mx,mn,d,h){ mx=max3(r,g,b); mn=min3(r,g,b); d=mx-mn; if(d==0) return 0
  if(mx==r) h=(g-b)/d+(g<b?6:0); else if(mx==g) h=(b-r)/d+2; else h=(r-g)/d+4; return h/6 }
function sat(r,g,b,   mx,mn,l){ mx=max3(r,g,b); mn=min3(r,g,b); l=(mx+mn)/2; if(mx==mn) return 0
  return l>0.5 ? (mx-mn)/(2-mx-mn) : (mx-mn)/(mx+mn) }
function tint(r,g,b,   l,q,p){ r/=255; g/=255; b/=255; l=lum(r,g,b)
  if(S<=0){ OR=OG=OB=int(l*255+0.5); return }
  q = l<0.5 ? l*(1+S) : l+S-l*S; p=2*l-q
  OR=int(h2c(p,q,H+1/3)*255+0.5); OG=int(h2c(p,q,H)*255+0.5); OB=int(h2c(p,q,H-1/3)*255+0.5) }
'

tone_params() {  # $1 modo, $2 tono → «H S» (0-1) o vacío si es neutro
  local c
  [[ "$2" == neutro || -z "$2" ]] && return 0
  read -r -a c <<<"${WPAL[$1:$2]:-}"
  [[ -n "${c[1]:-}" ]] || return 0
  awk -v rgb="$(hex2rgb "${c[1]}")" -v f="$([[ $1 == claro ]] && echo 0.9 || echo 0.7)" "$TONE_AWK"'
    BEGIN { split(rgb,v,","); r=v[1]/255; g=v[2]/255; b=v[3]/255
            s=sat(r,g,b)*f; if (s>1) s=1; printf "%.4f %.4f\n", hue(r,g,b), s }'
}

tint_hex() {  # #rrggbb → mismo color con el tono actual (TONE_H/TONE_S)
  [[ -n "${TONE_H:-}" ]] || { echo "$1"; return 0; }
  awk -v rgb="$(hex2rgb "$1")" -v H="$TONE_H" -v S="$TONE_S" "$TONE_AWK"'
    BEGIN { split(rgb,v,","); tint(v[1],v[2],v[3]); printf "#%02x%02x%02x\n", OR, OG, OB }'
}

tint_file() {  # tiñe los colores de fondo de un .colors de KDE o un .colorscheme de Konsole
  [[ -n "${TONE_H:-}" && -f "$1" ]] || return 0
  awk -v H="$TONE_H" -v S="$TONE_S" "$TONE_AWK"'
    /^\[/ { sec=$0 }
    {
      k=$0; sub(/=.*/,"",k); val=substr($0, length(k)+2)
      bgkey = (k ~ /^(BackgroundNormal|BackgroundAlternate|activeBackground|activeBlend|inactiveBackground|inactiveBlend)$/ \
               && sec !~ /Selection|ColorEffects/) || (k=="Color" && sec ~ /^\[Background/)
      if (bgkey && val ~ /^[0-9]+,[0-9]+,[0-9]+$/) {
        split(val,v,","); tint(v[1],v[2],v[3]); printf "%s=%d,%d,%d\n", k, OR, OG, OB; next
      }
      print
    }' "$1" > "$1.tono" && mv -- "$1.tono" "$1"
}
