import QtQuick

Column {
    id: meter
    property string label
    property string value
    property real frac: 0
    property color ink
    property color soft
    property color accent
    property string fam
    property string caption: ""
    property bool bar: true          // sin barra: solo etiqueta y valor (tiempo encendido)
    property real s: 1
    spacing: 9 * s

    Item {
        width: parent.width
        height: Math.max(lab.implicitHeight, val.implicitHeight)
        Text {
            id: lab
            anchors.bottom: parent.bottom
            text: meter.label
            font.family: meter.fam; font.pixelSize: 12 * meter.s; font.letterSpacing: 5 * meter.s
            color: meter.soft
        }
        Text {
            id: val
            anchors.right: parent.right; anchors.bottom: parent.bottom
            text: meter.value
            font.family: meter.fam; font.pixelSize: 16 * meter.s; font.weight: Font.Light
            color: meter.ink
        }
    }
    Rectangle {
        visible: meter.bar
        width: parent.width; height: Math.max(1, 2 * meter.s); radius: height / 2
        color: Qt.rgba(meter.ink.r, meter.ink.g, meter.ink.b, 0.14)
        Rectangle {
            height: parent.height; radius: 1
            width: parent.width * Math.max(0, Math.min(1, meter.frac))
            color: meter.accent
            Behavior on width { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
        }
    }
    Text {
        visible: meter.caption !== ""
        width: parent.width
        text: meter.caption
        elide: Text.ElideRight
        topPadding: -2
        font.family: meter.fam; font.pixelSize: 11 * meter.s; font.letterSpacing: meter.s
        color: meter.soft; opacity: 0.75
    }
}
