#!/bin/sh
# Minimo — al iniciar sesión: si Plasma se actualizó desde que Minimo compiló su versión del efecto
# de los bordes (arcoíris y parpadeo), KWin ya no la carga. Avisa con una notificación cómo volver a
# compilarla. No compila nada ni pide contraseñas, y termina enseguida.
conf="${XDG_CONFIG_HOME:-$HOME/.config}/minimo/efecto-bordes.conf"
[ -r "$conf" ] || exit 0
antes=$(sed -n 's/^KWIN=//p' "$conf")
if [ "${XDG_SESSION_TYPE:-}" = x11 ]; then b=kwin_x11; else b=kwin_wayland; fi
command -v "$b" >/dev/null 2>&1 || exit 0
ahora=$("$b" --version 2>/dev/null | awk 'NR == 1 { print $NF }')
[ -n "$antes" ] && [ -n "$ahora" ] && [ "$antes" != "$ahora" ] || exit 0
lang="__LANG__"
if [ "$lang" = en ]; then
  t="Minimo: animated window borders"
  m="Plasma was updated (KWin $antes → $ahora). To get the rainbow and the pulse back, run: bash minimo.sh --reconstruir-efecto"
else
  t="Minimo: bordes animados"
  m="Plasma se actualizó (KWin $antes → $ahora). Para que vuelvan el arcoíris y el parpadeo, ejecuta: bash minimo.sh --reconstruir-efecto"
fi
if command -v notify-send >/dev/null 2>&1; then
  notify-send -a Minimo -i preferences-desktop-color "$t" "$m"
elif command -v kdialog >/dev/null 2>&1; then
  kdialog --title "$t" --passivepopup "$m" 30
fi
exit 0
