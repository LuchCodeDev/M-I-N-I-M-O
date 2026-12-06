import QtQuick
import Qt.labs.folderlistmodel

// Minimo — convierte lo que guarda Plasma (un archivo, una ruta o un paquete de fondos de KDE
// como «Next» o «Altai») en la imagen exacta que hay que mostrar.
Item {
    id: r
    visible: false

    property string source
    property bool dark: false       // con el modo oscuro se prefiere la versión oscura del paquete
    property real want: 1920        // ancho de la pantalla: se elige la resolución justa

    readonly property string url: source === "" ? "" : (source.indexOf("://") > 0 ? source : "file://" + source)
    readonly property bool isPackage: url.indexOf("file://") === 0 && !/\.(png|jpe?g|webp|avif|jxl|bmp|gif|svgz?|tiff?|heic|heif)$/i.test(url)
    readonly property string base: isPackage ? url.replace(/\/+$/, "") : ""
    readonly property string basePath: decodeURIComponent(base.replace(/^file:\/\//, ""))

    // las carpetas del paquete solo se leen si de verdad es un paquete
    Loader {
        id: pkg
        active: r.isPackage
        sourceComponent: Item {
            readonly property alias light: light
            readonly property alias darkm: darkm
            readonly property int n: light.count + darkm.count
            FolderListModel { id: light; folder: r.base + "/contents/images"; showDirs: false; nameFilters: ["*.png", "*.jpg", "*.jpeg", "*.webp", "*.avif", "*.jxl"] }
            FolderListModel { id: darkm; folder: r.base + "/contents/images_dark"; showDirs: false; nameFilters: ["*.png", "*.jpg", "*.jpeg", "*.webp", "*.avif", "*.jxl"] }
        }
    }

    function bestOf(m, dir) {
        var best = "", bw = 0, big = "", gw = -1;
        for (var i = 0; i < m.count; i++) {
            var p = String(m.get(i, "filePath"));
            if (p.indexOf(dir) !== 0) continue;          // solo archivos de esa carpeta exacta
            var x = /^(\d+)x(\d+)/.exec(String(m.get(i, "fileName"))), w = x ? Number(x[1]) : 0;
            if (w >= r.want && (best === "" || w < bw)) { best = p; bw = w; }
            if (w > gw) { big = p; gw = w; }
        }
        var pick = best || big;
        return pick ? "file://" + pick : "";
    }

    readonly property string resolved: {
        if (!isPackage) return url;
        if (!pkg.item || pkg.item.n < 0) return "";
        var d = dark ? bestOf(pkg.item.darkm, basePath + "/contents/images_dark/") : "";
        return d || bestOf(pkg.item.light, basePath + "/contents/images/");
    }
}
