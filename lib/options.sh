#@ lib/options.sh — Tablas de opciones, rutas y valores por defecto
# Las tablas se leen por referencia (local -n) en ui.sh y wizard.sh: shellcheck no lo ve.
# shellcheck disable=SC2034
{
ACCENTS=(
  "auto|Automático (según el fondo)|214,168,92|222,185,125|209,158,72|#d6a85c|255,255,255|189,134,44|204,145,48|174,123,40|#bd862c|29,33,41|pizarra|bluegrey"
  "dorado|Dorado|214,168,92|222,185,125|209,158,72|#d6a85c|29,33,41|189,134,44|204,145,48|174,123,40|#bd862c|29,33,41|amarillo|paleorange"
  "amarillo|Amarillo|232,197,71|237,208,107|229,190,49|#e8c547|29,33,41|171,137,17|185,148,18|157,126,16|#ab8911|29,33,41|amarillo|yellow"
  "naranja|Naranja|239,125,69|242,151,107|237,109,46|#ef7d45|29,33,41|232,86,14|241,96,25|213,79,13|#e8560e|29,33,41|naranja|orange"
  "rojo|Rojo|224,106,95|231,138,129|220,86,74|#e06a5f|29,33,41|218,53,37|221,69,54|201,49,34|#da3525|255,255,255|rojo|red"
  "verde|Verde|108,192,143|137,204,165|91,185,130|#6cc08f|29,33,41|67,161,106|72,174,114|62,148,98|#43a16a|29,33,41|verde|green"
  "cian|Cian|79,193,209|111,204,217|61,187,204|#4fc1d1|29,33,41|40,153,168|43,165,181|37,141,155|#2899a8|29,33,41|cian|cyan"
  "azul|Azul|111,163,224|145,184,231|89,149,219|#6fa3e0|29,33,41|52,127,216|70,138,219|40,116,207|#347fd8|255,255,255|azul|blue"
  "morado|Morado|167,139,219|191,170,229|150,117,212|#a78bdb|29,33,41|125,81,205|138,99,210|112,63,200|#7d51cd|255,255,255|morado|violet"
  "gris|Gris|180,185,194|203,206,212|164,170,181|#b4b9c2|29,33,41|95,102,114|103,110,123|87,94,105|#5f6672|255,255,255|gris|grey"
)
WALL_LIST=(
  "pizarra|Pizarra (gris azulado)"
  "gris|Gris"
  "azul|Azul"
  "verde|Verde"
  "morado|Morado"
  "amarillo|Ámbar"
  "naranja|Naranja"
  "rojo|Vino"
  "cian|Cian"
)
declare -A WPAL=(
  ["oscuro:pizarra"]="#2a303d #46526a #6b7891 #4d5870 #1f242e #56627a #46516a #363f52 #2b3242 #9fb0cc"
  ["claro:pizarra"]="#c3ccda #dbe1ea #eef1f5 #d3dae5 #a6b1c3 #c4cdda #aab5c6 #8b98ae #76839a #ffffff"
  ["oscuro:azul"]="#203046 #34517c #5876a4 #3b5882 #182335 #44618c #34517c #283e60 #20324e #88ace3"
  ["claro:azul"]="#b8cae6 #d3e0f2 #eaf0f9 #cad8ee #98afd1 #b9cbe5 #9cb2d4 #7a96c0 #6481ac #ffffff"
  ["oscuro:verde"]="#274037 #40705e #649885 #477665 #1c3129 #50806e #40705e #315749 #27463b #97d4be"
  ["claro:verde"]="#bfded3 #d8ede5 #edf6f3 #d0e8df #a1c8ba #c0ded3 #a5cbbd #85b4a3 #70a08e #ffffff"
  ["oscuro:morado"]="#322344 #563878 #7c5d9f #5c407d #261934 #664888 #563878 #422c5c #35224b #b38edd"
  ["claro:morado"]="#cdbae3 #e2d5f0 #f1ebf8 #dbccec #b39bce #cebce2 #b6a0d0 #9a7ebb #8668a8 #ffffff"
  ["oscuro:amarillo"]="#433924 #75623b #9c8860 #7a6842 #322a1a #85724b #75623b #5a4b2e #493d24 #dac292"
  ["claro:amarillo"]="#e1d5bc #eee6d6 #f7f3ec #eae1ce #ccbc9d #e1d5bd #cebfa2 #b9a680 #a5926b #ffffff"
  ["oscuro:naranja"]="#423025 #73513d #9a7662 #795844 #32241b #83614d #73513d #593e2f #483225 #d7ac94"
  ["claro:naranja"]="#e0cabd #eee0d7 #f7f0ec #ead8ce #caaf9f #e0cbbe #cdb2a3 #b79682 #a3816d #ffffff"
  ["oscuro:rojo"]="#41262a #723e47 #9a626c #78454e #311c1f #824e57 #723e47 #583036 #47262b #d695a0"
  ["claro:rojo"]="#dfbec3 #edd8db #f7ecee #e9cfd3 #ca9fa6 #dfbfc4 #cca4aa #b6838c #a26e77 #ffffff"
  ["oscuro:cian"]="#243e43 #3b6b75 #60929c #42717a #1a2e32 #4b7b85 #3b6b75 #2e535a #244349 #92ceda"
  ["claro:cian"]="#bcdbe1 #d6eaee #ecf5f7 #cee6ea #9dc4cc #bddbe1 #a2c7ce #80afb9 #6b9ba5 #ffffff"
  ["oscuro:gris"]="#343434 #585858 #7e7e7e #5e5e5e #262626 #686868 #585858 #444444 #373737 #b6b6b6"
  ["claro:gris"]="#cecece #e2e2e2 #f2f2f2 #dcdcdc #b4b4b4 #cfcfcf #b8b8b8 #9c9c9c #888888 #ffffff"
)


# Tono del tema: las mismas paletas que los fondos («neutro» es el gris pizarra de siempre)
TONOS=( "neutro|Neutro (gris pizarra)" "${WALL_LIST[@]:1}" )
WALLS=( "actual|Mantener mi fondo actual" "acento|Igual que el acento" "${WALL_LIST[@]}" )
# Paquetes de íconos (paso 4): Papirus es el de siempre; los otros se descargan una sola vez
ICON_PACKS=(
  "papirus|Papirus|redondeados y coloridos; el de siempre de Minimo"
  "colloid|Colloid|planos y suaves · se descarga una vez"
  "tela|Tela Circle|aplicaciones en círculo, carpetas limpias · se descarga una vez"
  "kora|Kora|con degradados suaves, igual en claro y oscuro · se descarga una vez"
  "actual|Mantener mis íconos|no se cambia ningún ícono ni carpeta"
)
# Color de las carpetas: del acento, uno de la lista o el original del pack
CARPETA_MODOS=(
  "acento|Del color de acento|cambian con tu acento, también con Automático"
  "color|Elegir un color|uno de la lista de Minimo"
  "original|Original del pack|los colores que trae el pack"
)
# «actual» queda por compatibilidad (--carpetas actual = mantener mis íconos)
FOLDERS=(
  "actual|Dejar como están||"
  "acento|Igual que el acento||"
  "original|Original del pack||"
  "azul|Azul|blue|82,148,226"
  "rojo|Rojo|red|226,82,82"
  "verde|Verde|green|135,177,88"
  "amarillo|Amarillo|yellow|249,189,48"
  "naranja|Naranja|orange|238,146,58"
  "morado|Morado|violet|126,87,194"
  "cian|Cian|cyan|0,172,193"
  "grisazul|Gris azulado|bluegrey|96,125,139"
  "gris|Gris|grey|142,142,142"
)
FOLDER_COLORES=( "${FOLDERS[@]:3}" )   # «Elegir un color»: solo los colores
MODES=(
  "oscuro|Oscuro|gris pizarra, suave a la vista"
  "claro|Claro|gris perla luminoso"
)
DOLPHINS=(
  "minimal|Minimo|barra superior simple, con título (recomendado)"
  "kde|Por defecto de KDE|tal como viene en Plasma"
)
LAUNCHERS=(
  "distro|Logo de tu distribución|el logotipo oficial que trae tu sistema (Debian, Arch, Fedora…)"
  "gato|Gato|silueta de la cabeza de un gato, en negro o blanco"
  "arch|Arch|silueta, en blanco o negro"
  "arch-color|Arch (color)|el logotipo a color"
  "debian|Debian|silueta, en blanco o negro"
  "fedora|Fedora|silueta, en blanco o negro"
  "linux|Linux|silueta, en blanco o negro"
  "linux-color|Linux (color)|Tux a color"
  "linux2|Linux 2|silueta, en blanco o negro"
  "linux3|Linux 3|silueta, en blanco o negro"
  "mandriva|Mandriva|silueta, en blanco o negro"
  "mint|Mint|silueta, en blanco o negro"
  "mint-colot|Mint (color)|el logotipo a color"
  "nube-linux|Nube Linux|silueta, en blanco o negro"
  "opensuce|openSUSE|silueta, en blanco o negro"
  "opensuce-color|openSUSE (color)|el logotipo a color"
  "redhat|Red Hat|silueta, en blanco o negro"
  "redhat-color|Red Hat (color)|el logotipo a color"
  "ubuntu|Ubuntu|silueta, en blanco o negro"
  "ubuntu-color|Ubuntu (color)|a color, sobre un cuadrado naranja"
  "windows|Windows|silueta, en blanco o negro"
  "windows-color|Windows (color)|el logotipo a color"
  "zorin|Zorin|silueta, en blanco o negro"
)
# las imágenes de arriba (después de «distro» y «gato»): assets/icons/menu/<clave>.png
# las siluetas también vienen en blanco (assets/icons/menu/blanco/<clave>.png): se elige el color como con el gato
SILUETAS="arch debian fedora linux linux2 linux3 mandriva mint nube-linux opensuce redhat ubuntu windows zorin"
ICONOS_QUITADOS="terminal hexagono montana orbita rombo cuadricula"   # versiones anteriores: pasan al logo
WIDGETS=(
  "reloj|Reloj y fecha"
  "cpu|CPU"
  "ram|Memoria RAM"
  "gpu|Tarjeta gráfica (VRAM)"
  "disco|Disco"
  "procesos|Procesos que más consumen"
  "encendido|Tiempo encendido"
)
ORDENES=(
  "predeterminado|Predeterminado|CPU, memoria, gráfica, disco, tiempo encendido y procesos"
  "personalizado|Personalizado|tú eliges el orden de tu lista"
)
FUENTES=(
  "minimo|Minimo (Jost)|tipografía limpia y ligera en todo el escritorio (recomendado)"
  "actual|Mantener la actual|no se cambia la tipografía del escritorio"
)
TERMFONTS=(
  "mononoki|Mononoki|monoespaciada y redondeada, pensada para programar (recomendado)"
  "actual|Mantener la actual|la que ya usa tu terminal"
)
# los pasos de tipografía añaden «Ver cómo se ven» (no es una opción que se guarde)
VER_FUENTES="ver|Ver cómo se ven|abre una ventana con una muestra de cada una"
# shellcheck disable=SC2034  # se leen por referencia en pick()
FUENTES_VER=("${FUENTES[@]}" "$VER_FUENTES"); TERMFONTS_VER=("${TERMFONTS[@]}" "$VER_FUENTES")
PROMPTS=(
  "minimo|Minimo|usuario, máquina y carpeta en una línea limpia; escribes debajo (recomendado)"
  "actual|Mantener el actual|no se cambia tu prompt"
)
RESUMENES=(
  "si|Mostrar resumen|logo, sistema, hardware y colores de tu tema al abrir Konsole (recomendado)"
  "no|No mostrar|Konsole abre directo en el prompt"
)
SOUNDS=(
  "cristal|Cristal|tonos limpios y luminosos (recomendado)"
  "madera|Madera|tonos cálidos, cortos y suaves"
  "kde|Ocean|los sonidos originales de KDE"
)
BOTONES=(
  "breeze|Íconos actuales|minimizar, maximizar y cerrar de KDE"
  "color|Círculos de color|pequeños, en coral, ámbar y salvia, arriba a la derecha"
  "discreto|Íconos discretos|cerrar, maximizar y minimizar en gris, sin círculos"
)
# con un tema descargado, «breeze» deja los botones de ese tema
BOTONES_TEMA=( "breeze|Los del tema|minimizar, maximizar y cerrar del tema elegido" "${BOTONES[@]:1}" )
TEMAS=(
  "minimo|Minimo|Breeze con las tareas redondeadas de Minimo (recomendado)"
  "orchis|Orchis|barra y ventanas suaves y redondeadas · se descarga una vez"
  "graphite|Graphite|plano y sobrio, en gris grafito · se descarga una vez"
  "gently|Gently Color|ligero y translúcido · se descarga una vez"
)
BORDES=(
  "no|No, como KDE|sin bordes de color (recomendado)"
  "tema|Según el tema|una línea a juego con el modo y el tono"
  "acento|Color de acento|una línea del color de acento, también con Automático"
  "color|Elegir un color|de la lista de Minimo o uno propio (#RRGGBB)"
  "arcoiris|Arcoíris|colores suaves que rodean la ventana"
)
# el arcoíris y el parpadeo los dibuja la versión del efecto que compila Minimo (assets/rounded-corners/)
ARCOIRIS=(
  "estatico|Estático|los colores quedan quietos"
  "lento|Lento|una vuelta cada 20 s"
  "medio|Medio|una vuelta cada 8 s"
  "rapido|Rápido|una vuelta cada 3 s"
)
PARPADEOS=(
  "no|Fijo|el borde siempre igual"
  "si|Parpadeo suave|se enciende y se apaga despacio, cada 4 s"
)
# colores fijos del borde: los mismos del acento (sin «Automático») y uno propio
BORDE_COLORES=( "${ACCENTS[@]:1}" "personalizado|Personalizado (#RRGGBB)" )
BARRAS=(
  "una|Una barra flotante|todo en una sola barra abajo"
  "dos|Barra superior + dock|arriba menú, ventana activa, hora y bandeja; abajo tus apps"
)
BUSCADORES=(
  "minimal|Minimo|centrado en la pantalla, sin búsquedas web ni diccionario (recomendado)"
  "kde|Por defecto de Plasma|como viene"
)
LADOS=(
  "izquierda|Izquierda|debajo de la hora, a la izquierda"
  "derecha|Derecha|debajo de la hora, a la derecha"
)
ENTORNOS=(
  "no|No|un solo escritorio, como ahora"
  "si|Sí|Normal, Desarrollador, Juegos y Multimedia, cada uno con sus ventanas"
)
MENUS=(
  "minimal|Minimo|lista compacta, solo nombres, 3 botones de apagado sin texto (recomendado)"
  "kde|Por defecto de Plasma|el menú de inicio tal como viene"
)
CURSORES=(
  "breeze|Breeze|el cursor de KDE"
  "actual|Mantener el actual|no se cambia tu cursor"
)
ANIMS=(
  "minimo|Minimo|1.0|abrir, cerrar, minimizar y maximizar suaves; menús que se deslizan (recomendado)"
  "minimo_agil|Minimo ágil|0.7|las mismas animaciones nuevas, más rápidas"
  "kde|Las de KDE|1.0|las animaciones originales de Plasma"
  "ninguna|Sin animaciones|0|todo instantáneo"
)
}

CONF_DIR="$HOME/.config/minimo"
STATE="$CONF_DIR/minimo.conf"
BACKUP_DIR="$HOME/.config/minimo-backup"
XG="$HOME/.local/share/kxmlgui5"
D="$HOME/.local/share"
FILES=(kdeglobals kwinrc plasmarc ksplashrc klaunchrc breezerc konsolerc dolphinrc kscreenlockerrc krunnerrc
       plasma-org.kde.plasma.desktop-appletsrc plasmashellrc kcminputrc)

# Estado (valores por defecto)
S_MODO=oscuro; S_TONO=neutro; S_ACENTO=dorado; S_FONDO=acento; S_CARPETAS=acento
S_DOLPHIN=minimal; S_ICONO=distro; S_ANIM=minimo; S_WIDGETS=reloj; S_SONIDOS=cristal; S_GATO=auto; S_MENU=minimal
S_BOTONES=breeze; S_BARRA=una; S_BUSCADOR=minimal; S_LADO=izquierda; APPLIED_BARRA=""
S_ORDEN=""; S_FUENTE=minimo; S_FUENTE_TERM=mononoki; S_CURSOR=breeze
S_PROMPT=minimo; S_RESUMEN=si
S_ENTORNOS=no; APPLIED_ENT=""; ENT_IDS=""; ENT_ORIG=""
S_TEMA=minimo; S_BORDES=no; APPLIED_BORDES=""; S_ICONOS=papirus; S_ARCOIRIS=estatico; S_PARPADEO=no
# la opción recomendada de cada lista (la de por defecto): el asistente la marca y Enter la elige
declare -A RECOMENDADO=(
  [MODES]=$S_MODO [TONOS]=$S_TONO [ACCENTS]=$S_ACENTO [WALLS]=$S_FONDO [FOLDERS]=$S_CARPETAS [TEMAS]=$S_TEMA
  [ICON_PACKS]=$S_ICONOS [CARPETA_MODOS]=$S_CARPETAS
  [BOTONES]=$S_BOTONES [BOTONES_TEMA]=$S_BOTONES [BORDES]=$S_BORDES [ARCOIRIS]=$S_ARCOIRIS [PARPADEOS]=$S_PARPADEO [CURSORES]=$S_CURSOR [DOLPHINS]=$S_DOLPHIN
  [BARRAS]=$S_BARRA [ENTORNOS]=$S_ENTORNOS [LAUNCHERS]=$S_ICONO [CATS]=$S_GATO [MENUS]=$S_MENU
  [BUSCADORES]=$S_BUSCADOR [ANIMS]=$S_ANIM [LADOS]=$S_LADO [ORDENES]=predeterminado [FUENTES_VER]=$S_FUENTE
  [TERMFONTS_VER]=$S_FUENTE_TERM [PROMPTS]=$S_PROMPT [RESUMENES]=$S_RESUMEN [SOUNDS]=$S_SONIDOS
)

