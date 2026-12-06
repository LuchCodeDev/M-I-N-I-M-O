import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import QtQuick.Dialogs as QtDialogs
import QtCore
import org.kde.kirigami as Kirigami

// Minimo — página «Fondo del escritorio»: cambia la imagen sin perder el reloj ni los widgets.
ColumnLayout {
    id: root

    property var configDialog
    property var wallpaperConfiguration
    property var parentLayout
    signal configurationChanged()

    property string cfg_Image
    property string cfg_UserImage
    property string cfg_MinimoImage
    property bool cfg_Widgets
    property bool cfg_Clock
    property bool cfg_Cpu
    property bool cfg_Ram
    property bool cfg_Gpu
    property bool cfg_Disk
    property bool cfg_Procs
    property bool cfg_Uptime
    property string cfg_Side

    readonly property bool es: "__LANG__" === "es"
    function tr(s, e) { return root.es ? s : e; }
    readonly property bool anyMeter: cfg_Cpu || cfg_Ram || cfg_Gpu || cfg_Disk || cfg_Procs || cfg_Uptime

    spacing: 0

    ImageResolver {
        id: res
        source: root.cfg_Image
        dark: Kirigami.Theme.backgroundColor.hslLightness < 0.5
        want: 640
    }

    Kirigami.FormLayout {
        id: form
        Layout.fillWidth: true
        Component.onCompleted: {
            if (typeof appearanceRoot !== "undefined") twinFormLayouts.push(appearanceRoot.parentLayout);
        }

        Rectangle {
            id: frame
            Kirigami.FormData.label: root.tr("Imagen:", "Image:")
            implicitWidth: Kirigami.Units.gridUnit * 16
            implicitHeight: Math.round(implicitWidth * 9 / 16)
            color: Kirigami.Theme.alternateBackgroundColor
            border.width: 1
            border.color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.15)

            Image {
                id: preview
                anchors.fill: parent
                anchors.margins: 1
                source: res.resolved
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize.width: 640
            }
            QQC2.Label {
                anchors.centerIn: parent
                visible: preview.status !== Image.Ready
                text: root.tr("Sin imagen", "No image")
                opacity: 0.6
            }
        }

        RowLayout {
            spacing: Kirigami.Units.smallSpacing
            QQC2.Button {
                icon.name: "document-open"
                text: root.tr("Elegir imagen…", "Choose image…")
                onClicked: dialog.open()
            }
            QQC2.Button {
                icon.name: "edit-undo"
                text: root.tr("Fondo de Minimo", "Minimo wallpaper")
                visible: root.cfg_MinimoImage !== "" && res.url !== (root.cfg_MinimoImage.indexOf("://") > 0 ? root.cfg_MinimoImage : "file://" + root.cfg_MinimoImage)
                onClicked: root.cfg_Image = root.cfg_MinimoImage
            }
        }

        QQC2.Label {
            Layout.maximumWidth: Kirigami.Units.gridUnit * 20
            wrapMode: Text.Wrap
            font: Kirigami.Theme.smallFont
            opacity: 0.7
            text: root.tr("También puedes usar «Establecer como fondo» desde Dolphin: el reloj y los widgets se quedan.",
                          "You can also use “Set as Wallpaper” from Dolphin: the clock and widgets stay.")
        }

        Item { Kirigami.FormData.isSection: true }

        QQC2.CheckBox {
            id: showW
            Kirigami.FormData.label: root.tr("En esta pantalla:", "On this screen:")
            text: root.tr("Mostrar reloj y monitor", "Show clock and monitor")
            checked: root.cfg_Widgets
            onToggled: root.cfg_Widgets = checked
        }
        QQC2.CheckBox {
            Kirigami.FormData.label: root.tr("Mostrar:", "Show:")
            enabled: showW.checked
            text: root.tr("Fecha y hora", "Date and time")
            checked: root.cfg_Clock
            onToggled: root.cfg_Clock = checked
        }
        QQC2.CheckBox {
            enabled: showW.checked
            text: root.tr("Procesador", "Processor")
            checked: root.cfg_Cpu
            onToggled: root.cfg_Cpu = checked
        }
        QQC2.CheckBox {
            enabled: showW.checked
            text: root.tr("Memoria", "Memory")
            checked: root.cfg_Ram
            onToggled: root.cfg_Ram = checked
        }
        QQC2.CheckBox {
            enabled: showW.checked
            text: root.tr("Tarjeta gráfica", "Graphics card")
            checked: root.cfg_Gpu
            onToggled: root.cfg_Gpu = checked
        }
        QQC2.CheckBox {
            enabled: showW.checked
            text: root.tr("Disco", "Disk")
            checked: root.cfg_Disk
            onToggled: root.cfg_Disk = checked
        }
        QQC2.CheckBox {
            enabled: showW.checked
            text: root.tr("Procesos", "Processes")
            checked: root.cfg_Procs
            onToggled: root.cfg_Procs = checked
        }
        QQC2.CheckBox {
            enabled: showW.checked
            text: root.tr("Tiempo encendido", "Uptime")
            checked: root.cfg_Uptime
            onToggled: root.cfg_Uptime = checked
        }
        QQC2.ComboBox {
            Kirigami.FormData.label: root.tr("Monitor:", "Monitor:")
            enabled: showW.checked && root.anyMeter
            model: [root.tr("A la izquierda", "On the left"), root.tr("A la derecha", "On the right")]
            currentIndex: root.cfg_Side === "right" ? 1 : 0
            onActivated: (i) => root.cfg_Side = (i === 1 ? "right" : "left")
        }
    }

    QtDialogs.FileDialog {
        id: dialog
        title: root.tr("Elegir imagen", "Choose image")
        fileMode: QtDialogs.FileDialog.OpenFile
        nameFilters: [root.tr("Imágenes", "Images") + " (*.png *.jpg *.jpeg *.webp *.avif *.jxl *.bmp *.svg)"]
        currentFolder: StandardPaths.standardLocations(StandardPaths.PicturesLocation)[0]
        onAccepted: {
            root.cfg_Image = selectedFile.toString();
            root.cfg_UserImage = root.cfg_Image;
        }
    }
}
