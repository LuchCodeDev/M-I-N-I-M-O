import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.activities as Activities

// Minimo — Entornos: un ícono por entorno (actividad de KDE). Clic: cambiar de entorno.
// Con "solo abiertos" muestra únicamente los entornos usados en esta sesión (y nada si solo hay uno).
// Clic central sobre un entorno que no está en uso: lo quita de la barra.
PlasmoidItem {
    id: root
    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    readonly property bool onlyOpen: Plasmoid.configuration.onlyOpen
    property var opened: ({})
    property int openCount: 0

    function markOpen(id) {
        if (opened[id]) return;
        var o = Object.assign({}, opened); o[id] = true;
        opened = o; openCount = Object.keys(o).length;
    }
    function forget(id) {
        var o = Object.assign({}, opened); delete o[id];
        opened = o; openCount = Object.keys(o).length;
    }

    Activities.ActivityModel { id: acts }

    // ActivityModel ordena por nombre; aquí van en el orden de Minimo:
    // Normal, Desarrollador, Juegos, Multimedia (los demás entornos, al final)
    readonly property var orden: ["normal", "dev", "juegos", "multimedia"]
    property var lista: []
    property string currentId: ""

    function rango(icono, i) {
        var m = /minimo-entorno-([a-z]+)-/.exec(icono || "");
        var r = m ? orden.indexOf(m[1]) : -1;
        return r >= 0 ? r : 100 + i;
    }
    function rebuild() {
        var a = [];
        for (var i = 0; i < src.count; i++) {
            var it = src.itemAt(i);
            if (it) a.push({ id: it.aid, name: it.aname, icon: it.aicon, r: rango(it.aicon, i) });
        }
        a.sort(function (x, y) { return x.r - y.r; });
        lista = a;
    }

    Item {   // lee los entornos sin mostrarlos
        visible: false
        Repeater {
            id: src
            model: acts
            delegate: Item {
                required property var model
                readonly property string aid: model.id
                readonly property string aname: model.name || ""
                readonly property string aicon: model.iconSource || model.icon || ""
                readonly property bool acurrent: model.current
                onAnameChanged: Qt.callLater(root.rebuild)
                onAiconChanged: Qt.callLater(root.rebuild)
                onAcurrentChanged: if (acurrent) root.currentId = aid
                Component.onCompleted: if (acurrent) root.currentId = aid
            }
            onItemAdded: Qt.callLater(root.rebuild)
            onItemRemoved: Qt.callLater(root.rebuild)
        }
    }

    fullRepresentation: RowLayout {
        spacing: 2
        Layout.minimumWidth: implicitWidth
        Layout.preferredWidth: implicitWidth

        Repeater {
            model: root.lista
            delegate: Item {
                id: cell
                required property var modelData
                readonly property bool isCurrent: modelData.id === root.currentId
                readonly property bool shown: !root.onlyOpen || (root.openCount > 1 && root.opened[modelData.id] === true)
                onIsCurrentChanged: if (isCurrent) root.markOpen(modelData.id)
                Component.onCompleted: if (isCurrent) root.markOpen(modelData.id)

                visible: shown
                Layout.fillHeight: true
                Layout.preferredWidth: shown ? Kirigami.Units.iconSizes.small + Kirigami.Units.largeSpacing : 0
                implicitWidth: Layout.preferredWidth

                Kirigami.Icon {
                    id: ico
                    anchors.centerIn: parent
                    width: Kirigami.Units.iconSizes.small; height: width
                    source: cell.modelData.icon
                    opacity: cell.isCurrent ? 1 : (mouse.containsMouse ? 0.85 : 0.5)
                    Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                }
                Rectangle {   // punto de acento bajo el entorno activo
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: ico.bottom; anchors.topMargin: 3
                    width: cell.isCurrent ? 12 : 4; height: 3; radius: 1.5
                    color: Kirigami.Theme.highlightColor
                    opacity: cell.isCurrent ? 1 : 0
                    Behavior on width { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                    Behavior on opacity { NumberAnimation { duration: 220 } }
                }
                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    onClicked: (ev) => {
                        if (ev.button === Qt.MiddleButton) { if (!cell.isCurrent) root.forget(cell.modelData.id); return; }
                        acts.setCurrentActivity(cell.modelData.id, function () {});
                    }
                }
                PlasmaCore.ToolTipArea {
                    anchors.fill: parent
                    mainText: cell.modelData.name
                }
            }
        }
    }
}
