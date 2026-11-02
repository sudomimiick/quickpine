import QtQuick
import qs.common

// Adwaita's button: flat ("flat"), or a rounded grey pill; `suggested` fills it
// with the accent, `destructive` tints it red. An icon, a label, or both.
Rectangle {
    id: btn

    property string glyph: ""
    property string label: ""
    property bool flat: false
    property bool suggested: false
    property bool destructive: false
    property bool circular: false
    signal clicked

    readonly property color ink: btn.suggested ? Theme.colors.ink : btn.destructive ? Adw.destructive : Adw.text

    implicitWidth: btn.circular ? implicitHeight : row.implicitWidth + Adw.pad * (btn.label ? 1.4 : 0.9)
    implicitHeight: Theme.rem(2.6)
    width: implicitWidth
    height: implicitHeight
    radius: btn.circular ? height / 2 : Adw.small
    opacity: btn.enabled ? 1 : 0.45
    color: btn.suggested ? (hit.containsMouse ? Qt.lighter(Adw.accent, 1.08) : Adw.accent)
        : btn.flat ? (hit.containsMouse ? Adw.selected : "transparent")
        : btn.destructive ? Theme.alpha(Adw.destructive, hit.containsMouse ? 0.22 : 0.14)
        : (hit.containsMouse ? Adw.buttonHover : Adw.button)

    Accessible.role: Accessible.Button
    Accessible.name: btn.label

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Theme.rem(0.45)

        Glyph {
            visible: btn.glyph !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: btn.glyph
            color: btn.ink
            font.pixelSize: Adw.body * 1.15
        }
        GText {
            visible: btn.label !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: btn.label
            color: btn.ink
            font.weight: Font.DemiBold
        }
    }

    MouseArea {
        id: hit
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: btn.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: btn.clicked()
    }
}
