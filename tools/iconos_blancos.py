#!/usr/bin/env python3
"""Versiones en blanco de los íconos del menú que son siluetas negras.

Herramienta de desarrollo (no se incluye en minimo.sh). Solo usa la biblioteca estándar:
lee cada PNG de assets/icons/menu/, deja todos los píxeles en blanco con la misma
transparencia (alfa idéntico, píxel por píxel) y lo guarda en assets/icons/menu/blanco/.

  python3 -I tools/iconos_blancos.py              crea (o rehace) las versiones blancas
  python3 -I tools/iconos_blancos.py --comprobar  comprueba que existen, que el alfa es
                                                  idéntico y que todo lo visible es blanco
"""
import os
import struct
import sys
import zlib

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MENU = os.path.join(RAIZ, "assets", "icons", "menu")
BLANCO = os.path.join(MENU, "blanco")
# las siluetas negras; las que terminan en -color (y mint-colot) ya tienen sus colores
NEGROS = ["arch", "debian", "fedora", "linux", "linux2", "linux3", "mandriva", "mint",
          "nube-linux", "opensuce", "redhat", "ubuntu", "windows", "zorin"]
FIRMA = b"\x89PNG\r\n\x1a\n"


def trozos(datos):
    if datos[:8] != FIRMA:
        raise ValueError("no es un PNG")
    i = 8
    while i < len(datos):
        n, = struct.unpack(">I", datos[i:i + 4])
        tipo = datos[i + 4:i + 8]
        yield tipo, datos[i + 8:i + 8 + n]
        i += 12 + n


def paeth(a, b, c):
    p = a + b - c
    pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
    if pa <= pb and pa <= pc:
        return a
    return b if pb <= pc else c


def leer(ruta):
    """PNG de 8 bits sin entrelazar → (ancho, alto, lista de (r, g, b, a))."""
    with open(ruta, "rb") as f:
        datos = f.read()
    idat, paleta, trns = b"", None, b""
    for tipo, cuerpo in trozos(datos):
        if tipo == b"IHDR":
            ancho, alto, prof, color, _, _, entrelazado = struct.unpack(">IIBBBBB", cuerpo)
        elif tipo == b"PLTE":
            paleta = [tuple(cuerpo[i:i + 3]) for i in range(0, len(cuerpo), 3)]
        elif tipo == b"tRNS":
            trns = cuerpo
        elif tipo == b"IDAT":
            idat += cuerpo
    if prof != 8 or entrelazado or color not in (0, 2, 3, 4, 6):
        raise ValueError(f"{ruta}: formato no soportado (profundidad {prof}, color {color}, entrelazado {entrelazado})")
    canales = {0: 1, 2: 3, 3: 1, 4: 2, 6: 4}[color]
    fila = ancho * canales
    crudo = zlib.decompress(idat)
    previa = bytearray(fila)
    pix = []
    for y in range(alto):
        inicio = y * (fila + 1)
        filtro = crudo[inicio]
        linea = bytearray(crudo[inicio + 1:inicio + 1 + fila])
        for x in range(fila):
            a = linea[x - canales] if x >= canales else 0
            b = previa[x]
            c = previa[x - canales] if x >= canales else 0
            if filtro == 1:
                linea[x] = (linea[x] + a) & 255
            elif filtro == 2:
                linea[x] = (linea[x] + b) & 255
            elif filtro == 3:
                linea[x] = (linea[x] + ((a + b) >> 1)) & 255
            elif filtro == 4:
                linea[x] = (linea[x] + paeth(a, b, c)) & 255
        for x in range(ancho):
            v = linea[x * canales:(x + 1) * canales]
            if color == 6:
                pix.append(tuple(v))
            elif color == 4:
                pix.append((v[0], v[0], v[0], v[1]))
            elif color == 2:
                pix.append((v[0], v[1], v[2], 255))
            elif color == 0:
                pix.append((v[0], v[0], v[0], 255))
            else:
                r, g, b = paleta[v[0]]
                pix.append((r, g, b, trns[v[0]] if v[0] < len(trns) else 255))
        previa = linea
    return ancho, alto, pix


def escribir(ruta, ancho, alto, pix):
    """RGBA de 8 bits, sin filtros: el mismo resultado byte a byte cada vez."""
    def trozo(tipo, cuerpo):
        return struct.pack(">I", len(cuerpo)) + tipo + cuerpo + struct.pack(">I", zlib.crc32(tipo + cuerpo))
    crudo = bytearray()
    for y in range(alto):
        crudo.append(0)
        for r, g, b, a in pix[y * ancho:(y + 1) * ancho]:
            crudo += bytes((r, g, b, a))
    datos = (FIRMA + trozo(b"IHDR", struct.pack(">IIBBBBB", ancho, alto, 8, 6, 0, 0, 0))
             + trozo(b"IDAT", zlib.compress(bytes(crudo), 9)) + trozo(b"IEND", b""))
    with open(ruta, "wb") as f:
        f.write(datos)


def crear():
    os.makedirs(BLANCO, exist_ok=True)
    for n in NEGROS:
        ancho, alto, pix = leer(os.path.join(MENU, n + ".png"))
        escribir(os.path.join(BLANCO, n + ".png"), ancho, alto, [(255, 255, 255, a) for _, _, _, a in pix])
        print(f"  {n}.png  {ancho}×{alto}")


def comprobar():
    errores = []
    hay = sorted(f[:-4] for f in os.listdir(BLANCO) if f.endswith(".png")) if os.path.isdir(BLANCO) else []
    if hay != sorted(NEGROS):
        errores.append(f"en blanco/ hay {hay}, se esperaban {sorted(NEGROS)}")
    for n in NEGROS:
        ruta = os.path.join(BLANCO, n + ".png")
        if not os.path.exists(ruta):
            continue
        an, al, negro = leer(os.path.join(MENU, n + ".png"))
        bn, bl, blanco = leer(ruta)
        if (an, al) != (bn, bl):
            errores.append(f"{n}: tamaño {bn}×{bl}, el negro es {an}×{al}")
            continue
        if [p[3] for p in negro] != [p[3] for p in blanco]:
            errores.append(f"{n}: el alfa no es idéntico al del negro")
        if any(a > 0 and (r, g, b) != (255, 255, 255) for r, g, b, a in blanco):
            errores.append(f"{n}: hay píxeles visibles que no son blancos")
        oscuro = sum(1 for r, g, b, a in negro if a >= 128 and max(r, g, b) <= 64)
        visibles = sum(1 for p in negro if p[3] >= 128)
        if visibles and oscuro / visibles < 0.98:
            errores.append(f"{n}: el original no es una silueta negra ({oscuro}/{visibles} píxeles oscuros)")
    for e in errores:
        print("  ✗ " + e)
    if not errores:
        print(f"  ✓ {len(NEGROS)} íconos en blanco con el mismo alfa que los negros")
    return 1 if errores else 0


if __name__ == "__main__":
    sys.exit(comprobar() if sys.argv[1:] == ["--comprobar"] else crear())
