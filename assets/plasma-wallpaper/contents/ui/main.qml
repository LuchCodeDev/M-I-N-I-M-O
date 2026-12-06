import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5Support

// Minimo — fondo de pantalla con reloj y monitor dibujados en su sitio exacto.
// Al ser parte del fondo, Plasma nunca los mueve y no bloquean clics en el escritorio.
WallpaperItem {
    id: root

    readonly property var cfg: root.configuration
    readonly property bool widgets: cfg.Widgets
    readonly property bool showClock: widgets && cfg.Clock
    readonly property bool showMon: widgets && (cfg.Cpu || cfg.Ram || cfg.Gpu || cfg.Disk || cfg.Procs || cfg.Uptime)
    readonly property bool rightSide: cfg.Side === "right"

    readonly property string fam: "Jost"
    // colores del tema (claro u oscuro); los widgets no los usan directamente
    readonly property color themeInk: "__INK__"
    readonly property color themeSoft: "__SOFT__"
    // los widgets se leen sobre la imagen real: texto claro (el del modo oscuro) sobre fondos
    // oscuros y casi negro sobre fondos claros, sea cual sea el modo del tema
    readonly property bool bgKnown: bg.status === Image.Ready && imageColors.average.a > 0
    readonly property real bgLum: 0.2126 * imageColors.average.r + 0.7152 * imageColors.average.g + 0.0722 * imageColors.average.b
    readonly property bool bgDark: bgKnown ? bgLum < 0.5 : themeInk.hslLightness > 0.5
    readonly property color ink: bgDark ? "#eef1f6" : "#111317"
    readonly property color soft: bgDark ? "#c3cad6" : "#2a2f3a"
    readonly property color accent: __AUTO__ ? Kirigami.Theme.highlightColor : "__ACCHEX__"
    // tamaño relativo a una pantalla de 1920×1080
    readonly property real u: Math.max(0.6, Math.min(1.6, Math.min(width / 1920, height / 1080)))

    // color de acento automático (si está activado en Plasma, se toma del fondo)
    Kirigami.ImageColors { id: imageColors; source: bg }
    accentColor: imageColors.dominant

    ImageResolver {
        id: resolver
        source: String(root.cfg.Image || "")
        dark: root.themeInk.hslLightness > 0.5
        want: root.width
    }

    Image {
        id: bg
        anchors.fill: parent
        source: resolver.resolved
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        smooth: true
        cache: false
        sourceSize.width: root.width
        onStatusChanged: if (status === Image.Ready) imageColors.update()
    }

    // ---------------------------------------------------------------- reloj
    property var now: new Date()
    Timer {   // reloj: ya no se despierta cada segundo
        id: minuteTimer
        interval: 1000; repeat: true; triggeredOnStart: true
        running: root.showClock
        onTriggered: {
            root.now = new Date();
            // al cambiar el minuto, y como máximo cada 10 s (así se corrige solo tras suspender)
            interval = Math.min(10000, 60200 - (root.now.getSeconds() * 1000 + root.now.getMilliseconds()));
        }
    }

    Column {
        id: clock
        visible: root.showClock
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(root.height * 0.04)
        spacing: 14 * root.u
        opacity: 0
        property real shift: 18
        transform: Translate { y: clock.shift * root.u }

        Text {
            id: dayText
            property real track: 1.6
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.now.toLocaleDateString(Qt.locale(), "dddd").toUpperCase()
            font.family: root.fam; font.weight: Font.Light
            font.pixelSize: 78 * root.u; font.letterSpacing: 30 * root.u * track
            leftPadding: font.letterSpacing
            color: root.ink
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.now.toLocaleDateString(Qt.locale(), "d MMMM yyyy").toUpperCase()
            font.family: root.fam
            font.pixelSize: 20 * root.u; font.letterSpacing: 7 * root.u
            leftPadding: font.letterSpacing
            color: root.soft
        }
        Text {
            id: timeText
            anchors.horizontalCenter: parent.horizontalCenter
            text: "—  " + root.now.toLocaleTimeString(Qt.locale(), "HH:mm") + "  —"
            font.family: root.fam; font.weight: Font.Medium
            font.pixelSize: 22 * root.u; font.letterSpacing: 4 * root.u
            leftPadding: font.letterSpacing
            color: root.accent
            onTextChanged: if (!intro.running) tick.restart()
        }

        SequentialAnimation {
            id: intro
            running: root.showClock
            PauseAnimation { duration: 300 }
            ParallelAnimation {
                NumberAnimation { target: clock; property: "opacity"; to: 1; duration: 1400; easing.type: Easing.OutCubic }
                NumberAnimation { target: clock; property: "shift"; to: 0; duration: 1400; easing.type: Easing.OutCubic }
                NumberAnimation { target: dayText; property: "track"; to: 1; duration: 2000; easing.type: Easing.OutQuart }
            }
        }
        NumberAnimation { id: tick; target: timeText; property: "opacity"; from: 0.2; to: 1; duration: 900; easing.type: Easing.OutCubic }
    }

    // -------------------------------------------------------------- monitor
    property real cpu: 0
    property real memTotal: 1
    property real memAvail: 1
    property real diskTotal: 1
    property real diskUsed: 0
    property var procs: []
    property real lastTotal: 0
    property real lastIdle: 0
    property string gpuKind: ""
    property string gpuMode: ""
    property real gpuA: 0
    property real gpuB: 1
    property string gpuName: ""
    property string cpuName: ""
    property real uptime: -1

    // orden del monitor elegido en Minimo («Order»); lo que falte va al final en el orden de siempre
    readonly property var order: {
        var d = ["cpu", "ram", "gpu", "disco", "encendido", "procesos"], o = [];
        String(cfg.Order || "").split(",").forEach(function (k) { if (d.indexOf(k) >= 0 && o.indexOf(k) < 0) o.push(k); });
        d.forEach(function (k) { if (o.indexOf(k) < 0) o.push(k); });
        return o;
    }
    function shows(k) {
        switch (k) {
        case "cpu": return cfg.Cpu;
        case "ram": return cfg.Ram;
        case "gpu": return cfg.Gpu && gpuKind !== "";
        case "disco": return cfg.Disk;
        case "encendido": return cfg.Uptime && uptime >= 0;
        case "procesos": return cfg.Procs;
        }
        return false;
    }

    readonly property string script: decodeURIComponent(Qt.resolvedUrl("../code/stats.sh").toString().replace("file://", ""))
    property int polls: 0
    // CPU, RAM y disco cada 3 s (muy barato); procesos cada 6 s; tarjeta gráfica cada 15 s
    function cmd() {
        var p = cfg.Procs && polls % 2 === 0, g = cfg.Gpu && polls % 5 === 0;
        polls = (polls + 1) % 10;
        return "sh '" + script + "' " + (p ? "1" : "0") + " " + (g ? "1" : "0");
    }

    function gb(bytes) {
        var g = bytes / 1073741824;
        return g >= 100 ? Math.round(g).toString() : g.toFixed(1);
    }
    function since(sec) {   // 3 d 4 h · 2 h 15 min · 7 min
        var m = Math.floor(sec / 60), h = Math.floor(m / 60), d = Math.floor(h / 24);
        if (d > 0) return d + " d " + (h % 24) + " h";
        if (h > 0) return h + " h " + (m % 60) + " min";
        return m + " min";
    }
    function parse(out, wantProcs) {
        var lines = out.split("\n"), ps = [];
        for (var i = 0; i < lines.length; i++) {
            var f = lines[i].trim().split(/\s+/);
            if (f[0] === "cpu") {
                var v = f.slice(1).map(Number), total = 0;
                for (var j = 0; j < v.length; j++) total += v[j];
                var idle = v[3] + (v[4] || 0);
                if (lastTotal > 0 && total > lastTotal)
                    cpu = Math.max(0, Math.min(100, 100 * ((total - lastTotal) - (idle - lastIdle)) / (total - lastTotal)));
                lastTotal = total; lastIdle = idle;
            } else if (f[0] === "MemTotal:") { memTotal = Number(f[1]) * 1024;
            } else if (f[0] === "MemAvailable:") { memAvail = Number(f[1]) * 1024;
            } else if (f[0] === "DISK") { diskTotal = Number(f[1]) * 1024; diskUsed = Number(f[2]) * 1024;
            } else if (f[0] === "GPU") {
                gpuKind = f[1]; gpuMode = f[2];
                gpuA = Number(f[3]) || 0; gpuB = Number(f[4]) || 1;
                gpuName = f.slice(5).join(" ");
            } else if (f[0] === "CPUNAME") { cpuName = f.slice(1).join(" ");
            } else if (f[0] === "UPTIME") { uptime = Number(f[1]);
            } else if (f[0] === "PROC") { ps.push({ name: f.slice(3).join(" "), cpu: Number(f[1]) }); }
        }
        if (wantProcs) procs = ps;   // entre consultas se conserva la última lista
    }

    P5Support.DataSource {
        id: exec
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => {
            var a = source.split(" ");
            root.parse(data["stdout"] || "", a[a.length - 2] === "1");
            disconnectSource(source);
        }
    }
    Timer {   // solo consulta el sistema si el monitor está visible; cada 3 s
        interval: 3000; repeat: true; triggeredOnStart: true
        running: root.showMon
        onTriggered: exec.connectSource(root.cmd())
    }

    Column {
        id: mon
        visible: root.showMon
        width: 340 * root.u
        x: root.rightSide ? root.width - width - 72 * root.u : 72 * root.u
        // debajo de la fecha y hora, con un espacio de "tres dedos"
        y: root.showClock ? Math.min(clock.y + clock.height + 120 * root.u, root.height - height - 90 * root.u)
                          : Math.round(root.height * 0.08)
        spacing: 24 * root.u
        opacity: 0
        property real shift: 14
        transform: Translate { y: mon.shift * root.u }

        Repeater {
            model: root.order
            delegate: Loader {
                required property string modelData
                active: root.shows(modelData)
                visible: active
                sourceComponent: modelData === "cpu" ? cpuMeter : modelData === "ram" ? ramMeter
                               : modelData === "gpu" ? gpuMeter : modelData === "disco" ? diskMeter
                               : modelData === "encendido" ? upMeter : procList
            }
        }

        SequentialAnimation {
            running: root.showMon
            PauseAnimation { duration: 800 }
            ParallelAnimation {
                NumberAnimation { target: mon; property: "opacity"; to: 1; duration: 1300; easing.type: Easing.OutCubic }
                NumberAnimation { target: mon; property: "shift"; to: 0; duration: 1300; easing.type: Easing.OutCubic }
            }
        }
    }

    // ---------------------------------------------------- piezas del monitor
    // se apilan en el orden de «Order» (por defecto: CPU, memoria, gráfica, disco, encendido, procesos)
    Component {
        id: cpuMeter
        Meter {
            width: mon.width; s: root.u
            label: "CPU"; value: Math.round(root.cpu) + " %"; frac: root.cpu / 100
            caption: root.cpuName
            ink: root.ink; soft: root.soft; accent: root.accent; fam: root.fam
        }
    }
    Component {
        id: ramMeter
        Meter {
            width: mon.width; s: root.u
            label: "__L_MEM__"
            value: root.gb(root.memTotal - root.memAvail) + " / " + root.gb(root.memTotal) + " GB"
            frac: (root.memTotal - root.memAvail) / root.memTotal
            ink: root.ink; soft: root.soft; accent: root.accent; fam: root.fam
        }
    }
    Component {
        id: gpuMeter
        Meter {
            width: mon.width; s: root.u
            label: root.gpuKind === "dedicada" ? "VRAM" : "__L_IGPU__"
            value: root.gpuMode === "mem" ? root.gb(root.gpuA) + " / " + root.gb(root.gpuB) + " GB"
                 : root.gpuMode === "freq" ? Math.round(root.gpuA) + " / " + Math.round(root.gpuB) + " MHz"
                 : root.gpuMode === "reposo" ? "__L_SLEEP__" : "—"
            frac: (root.gpuMode === "mem" || root.gpuMode === "freq") ? root.gpuA / root.gpuB : 0
            caption: root.gpuName
            ink: root.ink; soft: root.soft; accent: root.accent; fam: root.fam
        }
    }
    Component {
        id: diskMeter
        Meter {
            width: mon.width; s: root.u
            label: "__L_DISK__"
            value: root.gb(root.diskUsed) + " / " + root.gb(root.diskTotal) + " GB"
            frac: root.diskUsed / root.diskTotal
            ink: root.ink; soft: root.soft; accent: root.accent; fam: root.fam
        }
    }
    Component {
        id: upMeter
        Meter {
            width: mon.width; s: root.u
            label: "__L_UP__"; value: root.since(root.uptime); bar: false
            ink: root.ink; soft: root.soft; accent: root.accent; fam: root.fam
        }
    }
    Component {
        id: procList
        Column {
            width: mon.width
            spacing: 10 * root.u
            Text {
                text: "__L_PROC__"
                font.family: root.fam; font.pixelSize: 12 * root.u; font.letterSpacing: 5 * root.u
                color: root.soft
            }
            Repeater {
                model: root.procs
                delegate: Item {
                    width: mon.width; height: pname.implicitHeight
                    Rectangle {
                        width: 4 * root.u; height: width; radius: width / 2
                        anchors.verticalCenter: parent.verticalCenter
                        color: index === 0 ? root.accent : Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.3)
                    }
                    Text {
                        id: pname
                        x: 14 * root.u; width: parent.width - 80 * root.u
                        text: modelData.name; elide: Text.ElideRight
                        font.family: root.fam; font.pixelSize: 14 * root.u; font.weight: Font.Light
                        color: root.ink
                    }
                    Text {
                        anchors.right: parent.right
                        text: modelData.cpu.toFixed(1) + " %"
                        font.family: root.fam; font.pixelSize: 14 * root.u; font.weight: Font.Light
                        color: index === 0 ? root.accent : root.soft
                    }
                }
            }
        }
    }
}
