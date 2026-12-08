#!/usr/bin/env python3
# Minimo: cambia el color de las carpetas de Kora (que son azules fijas) a otro color.
#
#   carpetas.py CARPETA-DEL-TEMA "#rrggbb"
#
# Solo toca las carpetas (places/scalable/folder*.svg y user-*.svg, sin la papelera) y, dentro de ellas,
# solo los colores del azul de Kora: se giran al tono elegido conservando sus luces y sombras, así el
# degradado y los dibujos de cada carpeta se ven igual. Los demás colores (carpetas rojas, verdes…) no
# cambian. Los enlaces se dejan como están: apuntan a los archivos que se recolorean.
import colorsys
import os
import re
import sys

BASE = (0, 131, 213)            # el azul principal de las carpetas de Kora
VENTANA = 25 / 360              # tonos a ±25° de ese azul
SAT_MIN = 0.30                  # por debajo son grises o blancos: no son el azul de la carpeta
COLOR = re.compile(r'#([0-9a-fA-F]{6})\b|#([0-9a-fA-F]{3})\b|rgb\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)\s*\)')


def hls(rgb):
    return colorsys.rgb_to_hls(*(c / 255 for c in rgb))


def hexa(h, l, s):
    r, g, b = colorsys.hls_to_rgb(h, l, s)
    return '#%02x%02x%02x' % tuple(round(max(0, min(1, c)) * 255) for c in (r, g, b))


def mapper(destino):
    bh, bl, bs = hls(BASE)
    th, tl, ts = hls(destino)

    def cambia(m):
        if m.group(1):
            rgb = tuple(int(m.group(1)[i:i + 2], 16) for i in (0, 2, 4))
        elif m.group(2):
            rgb = tuple(int(c * 2, 16) for c in m.group(2))
        else:
            rgb = tuple(min(255, int(m.group(i))) for i in (3, 4, 5))
        h, l, s = hls(rgb)
        d = abs((h - bh + 0.5) % 1 - 0.5)
        if s < SAT_MIN or d > VENTANA:
            return m.group(0)
        # el tono pasa al elegido; la luz se mueve a medias y la saturación se conserva casi toda,
        # así las carpetas quedan tan vivas como las de Kora (con un gris, quedan grises)
        return hexa((h + th - bh) % 1, max(0.03, min(0.97, l + (tl - bl) * 0.5)), max(0, min(1, s * (ts / bs) ** 0.5)))
    return cambia


def carpetas(raiz):
    d = os.path.join(raiz, 'places', 'scalable')
    for fn in sorted(os.listdir(d)):
        p = os.path.join(d, fn)
        if os.path.islink(p) or not fn.endswith('.svg') or fn.startswith('user-trash'):
            continue
        if fn.startswith('folder') or fn.startswith('user-'):
            yield p


def main(argv):
    if len(argv) != 3 or not re.fullmatch(r'#?[0-9a-fA-F]{6}', argv[2]):
        sys.stderr.write('uso: carpetas.py CARPETA "#rrggbb"\n')
        return 2
    h = argv[2].lstrip('#')
    cambia = mapper(tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)))
    n = 0
    for p in carpetas(argv[1]):
        with open(p, encoding='utf-8', errors='surrogateescape') as f:
            texto = f.read()
        nuevo = COLOR.sub(cambia, texto)
        if nuevo != texto:
            with open(p, 'w', encoding='utf-8', errors='surrogateescape') as f:
                f.write(nuevo)
            n += 1
    print(n)
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
