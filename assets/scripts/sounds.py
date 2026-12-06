#!/usr/bin/env python3
# Minimo — compone un tema de sonidos minimalista (solo Python estándar).
# Uso: sounds.py <timbre> <carpeta-del-tema>        tema completo
#      sounds.py <timbre> --uno <archivo.wav>       solo el sonido de muestra
import math, os, random, shutil, struct, sys, wave

SR = 44100
NOTE = {"C4": 261.63, "G4": 392.00, "A4": 440.00, "B4": 493.88, "C5": 523.25, "D5": 587.33,
        "E5": 659.25, "G5": 783.99, "A5": 880.00, "C6": 1046.50, "E6": 1318.51}

# parciales: (relación de frecuencia, volumen, velocidad de caída relativa)
TIMBRES = {
    "cristal": {"partials": [(1, 1.0, 1.0), (2.0, 0.16, 0.6), (3.0, 0.05, 0.4), (4.17, 0.035, 0.25)],
                "attack": 0.006, "tau": 0.42, "shift": 1.0},
    "madera":  {"partials": [(1, 1.0, 1.0), (3.93, 0.10, 0.25), (9.2, 0.025, 0.1)],
                "attack": 0.003, "tau": 0.22, "shift": 0.5},
}

# (nota, inicio s, duración relativa, volumen)
EVENTS = {
    "msg":    [("E5", 0, .5, 1), ("A5", .11, .7, 1)],
    "mail":   [("G5", 0, .5, 1), ("C6", .12, .7, 1)],
    "info":   [("A5", 0, .9, 1)],
    "ok":     [("E5", 0, .5, .8), ("A5", .09, .5, .8), ("E6", .18, .9, .7)],
    "warn":   [("D5", 0, .4, 1), ("D5", .16, .6, 1)],
    "err":    [("E5", 0, .45, 1), ("B4", .14, .8, 1)],
    "ask":    [("C5", 0, .4, 1), ("G5", .12, .7, 1)],
    "tick":   [("C6", 0, .05, 1)],
    "add":    [("C5", 0, .4, 1), ("E5", .07, .4, 1), ("G5", .14, .7, 1)],
    "remove": [("G5", 0, .4, 1), ("E5", .07, .4, 1), ("C5", .14, .7, 1)],
    "low":    [("A4", 0, .5, 1), ("A4", .22, .7, 1)],
    "login":  [("C4", 0, 1.5, .9), ("G4", .18, 1.4, .8), ("C5", .36, 1.3, .7), ("E5", .54, 1.2, .6), ("G5", .72, 1.1, .5)],
    "logout": [("G5", 0, 1.0, .5), ("E5", .16, 1.0, .6), ("C5", .32, 1.0, .7), ("G4", .48, 1.2, .8)],
    "vol":    [("A5", 0, .04, 1)],
    "attn":   [("A5", 0, .6, 1)],
    "shot":   [("E6", 0, .04, 1), ("C6", .07, .05, 1)],
    "trash":  "noise",
}
PEAK = {"tick": .12, "vol": .10, "shot": .14, "trash": .16, "login": .30, "logout": .28}

NAMES = {
    "message-new-instant": "msg", "message": "msg", "message-new-email": "mail",
    "dialog-information": "info", "complete": "ok", "outcome-success": "ok",
    "dialog-warning": "warn", "dialog-error": "err", "outcome-failure": "err", "dialog-question": "ask",
    "bell": "tick", "bell-terminal": "tick", "bell-window-system": "tick",
    "device-added": "add", "service-login": "add", "power-plug": "add",
    "device-removed": "remove", "service-logout": "remove", "power-unplug": "remove",
    "battery-low": "low", "battery-caution": "low",
    "desktop-login": "login", "desktop-logout": "logout", "theme-demo": "login",
    "audio-volume-change": "vol", "window-attention": "attn",
    "trash-empty": "trash", "screen-capture": "shot", "camera-shutter": "shot",
}


def render(key, timbre):
    t = TIMBRES[timbre]
    ev = EVENTS[key]
    if ev == "noise":                       # soplo suave y filtrado
        n = int(SR * 0.42)
        random.seed(7)
        out, lp1, lp2 = [], 0.0, 0.0
        cut = 0.05 if timbre == "madera" else 0.09
        for i in range(n):
            x = random.uniform(-1, 1)
            lp1 += cut * (x - lp1)
            lp2 += cut * (lp1 - lp2)
            env = math.sin(math.pi * i / n) ** 2
            out.append((lp1 - lp2) * env)
    else:
        end = max(s + max(0.12, d * t["tau"] / 0.42 * 4.5) for _, s, d, _ in ev) + 0.05
        out = [0.0] * int(SR * end)
        for name, start, dur, gain in ev:
            f0 = NOTE[name] * t["shift"]
            tau = max(0.012, t["tau"] * dur / 0.6)
            i0 = int(start * SR)
            n = min(len(out) - i0, int(tau * 4.5 * SR))
            att = max(1, int(t["attack"] * SR))
            for ratio, amp, dk in t["partials"]:
                f = f0 * ratio
                if f > SR / 2.2:
                    continue
                w = 2 * math.pi * f / SR
                k = 1.0 / (tau * dk * SR)
                a = amp * gain
                for i in range(n):
                    env = math.exp(-i * k)
                    if i < att:
                        env *= 0.5 - 0.5 * math.cos(math.pi * i / att)
                    out[i0 + i] += a * env * math.sin(w * i)
    # sala pequeña: ecos breves y suaves
    taps = [(0.023, .22), (0.037, .17), (0.053, .12), (0.079, .08), (0.113, .05)]
    tail = int(0.15 * SR)
    dry = out + [0.0] * tail
    wet = dry[:]
    for d, g in taps:
        di = int(d * SR)
        for i in range(di, len(dry)):
            wet[i] += g * dry[i - di]
    # normaliza, recorta el silencio final y suaviza el cierre
    peak = max(1e-9, max(abs(x) for x in wet))
    target = PEAK.get(key, .22)
    last = len(wet) - 1
    while last > 0 and abs(wet[last]) < peak * 0.01:
        last -= 1
    fade = int(0.08 * SR)
    wet = wet[:last + fade]
    L = len(wet)
    for i in range(L):
        wet[i] *= target / peak
        if i > L - fade:
            wet[i] *= (L - i) / fade
    return wet


def write_wav(path, data):
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, x)) * 32767)) for x in data))


def main():
    timbre = sys.argv[1]
    if sys.argv[2] == "--uno":
        write_wav(sys.argv[3], render("login", timbre))
        return
    root = sys.argv[2]
    stereo = os.path.join(root, "stereo")
    os.makedirs(stereo, exist_ok=True)
    nice = {"cristal": "Cristal", "madera": "Madera"}[timbre]
    with open(os.path.join(root, "index.theme"), "w") as fh:
        fh.write("[Sound Theme]\nName=Minimo %s\nComment=Sonidos minimalistas y elegantes\n"
                 "Inherits=freedesktop\nDirectories=stereo\n\n[stereo]\nOutputProfile=stereo\n" % nice)
    done = {}
    for name, key in NAMES.items():
        dst = os.path.join(stereo, name + ".wav")
        if key in done:
            try:
                os.link(done[key], dst)      # mismo sonido: un solo archivo en disco
            except OSError:
                shutil.copyfile(done[key], dst)
        else:
            write_wav(dst, render(key, timbre))
            done[key] = dst


main()
