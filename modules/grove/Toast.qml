import QtQuick
import qs.common
import qs.services

// The note at the bottom after a change (Adwaita's toast): what changed, and Undo.
Rectangle {
    id: toast

    property bool up: false

    width: row.implicitWidth + Adw.pad * 2
    height: Theme.rem(3.1)
    radius: height / 2
    color: Adw.popover
    border.width: 1
    border.color: Adw.line
    opacity: toast.up ? 1 : 0
    visible: opacity > 0

    Behavior on opacity {
        NumberAnimation { duration: Theme.anim.fast }
    }

    Connections {
        target: Grove
        function onNotedChanged() {
            toast.up = true;
            hide.restart();
        }
    }

    Timer {
        id: hide
        interval: 4000
        onTriggered: toast.up = false
    }

    HoverHandler {
        onHoveredChanged: hovered ? hide.stop() : hide.restart()
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Adw.pad

        GText {
            anchors.verticalCenter: parent.verticalCenter
            text: Grove.note
        }
        GroveButton {
            anchors.verticalCenter: parent.verticalCenter
            visible: Grove.history.length > 0 && !Grove.note.startsWith("Undone")
            flat: true
            label: "Undo"
            onClicked: Grove.undo()
        }
        GroveButton {
            anchors.verticalCenter: parent.verticalCenter
            flat: true
            circular: true
            glyph: "󰅖"
            onClicked: toast.up = false
        }
    }
}
