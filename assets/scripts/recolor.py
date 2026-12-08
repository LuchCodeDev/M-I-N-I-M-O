#!/usr/bin/env python3
# Minimo: recolorea un tema descargado (estilo de Plasma o decoración Aurorae) con los colores de Minimo.
#
#   recolor.py plasma  CARPETA --fondo "#ffffff,#f5f5f5" --acento "#4285f4" --estilos "Background=#2b313c,…"
#   recolor.py aurorae CARPETA --activa "#212121" --inactiva "#1c1c1c" --titulo "#2b313c" --titulo-inactivo "#272c36"
#                      --texto "228,231,238" --texto-inactivo "128,136,151" --estilos "Background=#2b313c,…"
#
# Solo cambia los colores fijos que se le indican, y nunca dentro de máscaras, sombras, guías ni <defs>,
# así que los íconos, sombras y transparencias del tema quedan igual. Lee y escribe .svg y .svgz.
#  - plasma: los fondos («--fondo») y los detalles de acento («--acento») pasan a usar las clases
#    ColorScheme-Background y ColorScheme-Highlight: Plasma los pinta con tu esquema de colores
#    (modo, tono y acento, también el automático), y la opacidad de cada pieza se conserva.
#  - aurorae: la barra de título activa e inactiva toma los colores de Minimo y el texto del título
#    sale del archivo <tema>rc. Además se cambian los valores por defecto de la hoja de estilo del
#    tema, así la decoración se ve con los colores de Minimo aunque KWin no aplique el esquema.
import gzip
import os
import re
import sys

TOKEN = re.compile(r'<!--.*?-->|<!\[CDATA\[.*?\]\]>|<\?.*?\?>|<!DOCTYPE[^>]*>'
                   r'|<(/?)([A-Za-z_][\w:.-]*)((?:[^>"\']|"[^"]*"|\'[^\']*\')*?)(/?)>', re.S)
ATTR = re.compile(r'([\w:.-]+)\s*=\s*("[^"]*"|\'[^\']*\')', re.S)
SKIP_ID = re.compile(r'(^|-)(mask|shadow|hint)(-|$)')
FRAME_ID = re.compile(r'^(?:[a-z0-9]+-)*(center|top|bottom|left|right|topleft|topright|bottomleft|bottomright)$')
SURFACES = re.compile(r'(^|/)(dialogs/background|widgets/(background|panel-background|tooltip|'
                      r'translucentbackground|plasmoidheading|frame|toolbar|pager))\.svgz?$')
OPACITY_MIN = 0.15          # por debajo son brillos o separadores casi invisibles: se dejan como están


def norm(c):
    c = c.strip().lower()
    if re.fullmatch(r'#[0-9a-f]{3}', c):
        c = '#' + ''.join(x * 2 for x in c[1:])
    return c


def colours(arg):
    return {norm(c) for c in arg.split(',') if c.strip()} if arg else set()


def styles(arg):  # «Background=#2b313c,Text=#eef1f6» → {"Background": "#2b313c", …}
    out = {}
    for part in (arg or '').split(','):
        if '=' in part:
            k, v = part.split('=', 1)
            out[k.strip()] = v.strip()
    return out


def parse_style(s):
    out = []
    for kv in s.split(';'):
        if ':' in kv:
            k, v = kv.split(':', 1)
            out.append([k.strip(), v.strip()])
    return out


def num(v, default=1.0):
    try:
        return float(v)
    except (TypeError, ValueError):
        return default


class Tag:
    def __init__(self, body):
        self.attrs = [[m.group(1), m.group(2)[1:-1]] for m in ATTR.finditer(body)]

    def get(self, k):
        for a in self.attrs:
            if a[0] == k:
                return a[1]
        return None

    def set(self, k, v):
        for a in self.attrs:
            if a[0] == k:
                a[1] = v
                return
        self.attrs.append([k, v])

    def prop(self, k):  # valor efectivo de una propiedad: style manda sobre el atributo
        for sk, sv in parse_style(self.get('style') or ''):
            if sk == k:
                return sv
        return self.get(k)

    def set_prop(self, k, v):
        items = parse_style(self.get('style') or '')
        if any(sk == k for sk, _ in items):
            self.set('style', ';'.join(f'{a}:{v if a == k else b}' for a, b in items))
            self.attrs = [a for a in self.attrs if a[0] != k]   # sin atributo duplicado que confunda
        else:
            self.set(k, v)

    def set_class(self, role):
        cls = [c for c in (self.get('class') or '').split() if not c.startswith('ColorScheme-')]
        self.set('class', ' '.join(cls + [f'ColorScheme-{role}']))

    def render(self, name, closing):
        attrs = ''.join(f' {k}="{v}"' for k, v in self.attrs)
        return f'<{name}{attrs}{" /" if closing else ""}>'


def recolor_svg(text, mode, opts, rel):
    out, pos, stack, changed, used = [], 0, [], 0, set()
    surface = bool(SURFACES.search(rel))
    for m in TOKEN.finditer(text):
        out.append(text[pos:m.start()])
        pos = m.end()
        tok = m.group(0)
        if m.group(2) is None:                 # comentario, CDATA, <?xml?>
            out.append(tok)
            continue
        end, name, body, selfclose = m.group(1), m.group(2), m.group(3), m.group(4)
        if end:
            while stack and stack[-1]['name'] != name:
                stack.pop()
            if stack:
                stack.pop()
            out.append(tok)
            continue
        parent = stack[-1] if stack else {'skip': False, 'frame': False, 'op': 1.0, 'deco': None}
        tag = Tag(body)
        ident = tag.get('id') or ''
        local = name.split(':')[-1]
        skip = parent['skip'] or local in ('defs', 'style', 'mask', 'clipPath', 'namedview') or bool(SKIP_ID.search(ident))
        frame = parent['frame'] or bool(FRAME_ID.match(ident))
        op = parent['op'] * num(tag.prop('opacity'))
        deco = parent['deco']
        if ident.startswith('decoration-inactive') or ident.startswith('inactive'):
            deco = 'inactive'
        elif ident.startswith('decoration') and deco is None:
            deco = 'active'
        new = None
        if not skip:
            fill = norm(tag.prop('fill') or '')
            stroke = norm(tag.prop('stroke') or '')
            eff = op * num(tag.prop('fill-opacity'))
            if mode == 'plasma':
                if fill in opts['acento'] or stroke in opts['acento']:
                    role = 'Highlight'
                    if fill in opts['acento']:
                        tag.set_prop('fill', 'currentColor')
                    if stroke in opts['acento']:
                        tag.set_prop('stroke', 'currentColor')
                    tag.set_class(role)
                    used.add(role)
                    new = tag
                elif fill in opts['fondo'] and surface and frame and eff >= OPACITY_MIN:
                    tag.set_prop('fill', 'currentColor')
                    tag.set_class('Background')
                    used.add('Background')
                    new = tag
            elif deco is not None:
                target = opts['titulo'] if deco == 'active' else opts['titulo-inactivo']
                pool = opts['activa'] if deco == 'active' else opts['inactiva']
                if fill in pool and target and eff >= OPACITY_MIN:
                    tag.set_prop('fill', target)
                    new = tag
        if new is not None:
            changed += 1
            out.append(new.render(name, bool(selfclose)))
        else:
            out.append(tok)
        if not selfclose:
            stack.append({'name': name, 'skip': skip, 'frame': frame, 'op': op, 'deco': deco})
    out.append(text[pos:])
    text = ''.join(out)

    # hoja de estilo del tema: valores por defecto con los colores de Minimo
    def rule(mm):
        role, decl = mm.group(1), mm.group(2)
        v = opts['estilos'].get(role)
        if not v:
            return mm.group(0)
        return f'.ColorScheme-{role}{{{re.sub(r"(?<![-\w])(color|stop-color)\s*:\s*#[0-9A-Fa-f]{3,6}", lambda c: c.group(1) + ":" + v, decl)}}}'
    if opts['estilos']:
        text = re.sub(r'\.ColorScheme-(\w+)\s*\{([^}]*)\}', rule, text)
    # si se usaron clases y el archivo no tiene hoja de estilo, Plasma necesita una para aplicarlas
    if used and 'current-color-scheme' not in text:
        css = ''.join(f'.ColorScheme-{r}{{color:{opts["estilos"].get(r, "#888888")};}}' for r in sorted(used))
        text = re.sub(r'(<svg\b(?:[^>"\']|"[^"]*"|\'[^\']*\')*>)',
                      lambda s: s.group(1) + f'<style type="text/css" id="current-color-scheme">{css}</style>', text, count=1)
    return text, changed


def recolor_rc(path, opts):
    with open(path, encoding='utf-8', errors='replace') as f:
        lines = f.read().split('\n')
    keys = {'ActiveTextColor': opts['texto'], 'InactiveTextColor': opts['texto-inactivo'], 'UseTextShadow': 'false'}
    seen, out, group = set(), [], ''
    for ln in lines:
        if ln.startswith('['):
            group = ln.strip()
        k = ln.split('=', 1)[0].strip()
        if group == '[General]' and k in keys and keys[k]:
            if k in seen:
                continue                       # claves repetidas en el tema: queda una sola
            seen.add(k)
            ln = f'{k}={keys[k]}'
        out.append(ln)
    if '[General]' in [ln.strip() for ln in out]:
        i = [ln.strip() for ln in out].index('[General]') + 1
        for k, v in keys.items():
            if v and k not in seen:
                out.insert(i, f'{k}={v}')
    with open(path, 'w', encoding='utf-8') as f:
        f.write('\n'.join(out))


def main(argv):
    if len(argv) < 3 or argv[1] not in ('plasma', 'aurorae'):
        sys.stderr.write(__doc__ or 'uso: recolor.py plasma|aurorae CARPETA …\n')
        return 2
    mode, root = argv[1], argv[2]
    raw = {}
    it = iter(argv[3:])
    for a in it:
        if a.startswith('--'):
            raw[a[2:]] = next(it, '')
    opts = {'fondo': colours(raw.get('fondo')), 'acento': colours(raw.get('acento')),
            'activa': colours(raw.get('activa')), 'inactiva': colours(raw.get('inactiva')),
            'titulo': raw.get('titulo', ''), 'titulo-inactivo': raw.get('titulo-inactivo', ''),
            'texto': raw.get('texto', ''), 'texto-inactivo': raw.get('texto-inactivo', ''),
            'estilos': styles(raw.get('estilos'))}
    total = 0
    for dp, dirs, files in os.walk(root):
        dirs[:] = [d for d in dirs if d != 'icons']        # los íconos del tema no se tocan
        for fn in files:
            p = os.path.join(dp, fn)
            rel = os.path.relpath(p, root)
            if mode == 'aurorae' and fn.endswith('rc'):
                recolor_rc(p, opts)
                continue
            if not (fn.endswith('.svg') or fn.endswith('.svgz')):
                continue
            with open(p, 'rb') as f:
                data = f.read()
            gz = data[:2] == b'\x1f\x8b'
            text = (gzip.decompress(data) if gz else data).decode('utf-8', errors='surrogateescape')
            new, n = recolor_svg(text, mode, opts, rel)
            if new != text:
                b = new.encode('utf-8', errors='surrogateescape')
                with open(p, 'wb') as f:
                    f.write(gzip.compress(b, mtime=0) if gz else b)
            total += n
    print(total)
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
