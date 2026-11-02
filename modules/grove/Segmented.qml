import QtQuick
import qs.common

// A few buttons side by side, one chosen (libadwaita's toggle group).
Rectangle {
    id: seg

    property var options: []      // [[value, label], …]
    property var current
    signal picked(var value)

    implicitWidth: row.implicitWidth + Theme.rem(0.4)
    implicitHeight: Theme.rem(2.6)
    radius: Adw.small + 2
    color: Adw.field

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Theme.rem(0.2)

        Repeater {
            model: seg.options

            Rectangle {
                id: opt
                required property var modelData
                readonly property bool chosen: String(seg.current) === String(opt.modelData[0])

                width: label.implicitWidth + Adw.pad * 1.4
                height: seg.height - Theme.rem(0.4)
                radius: Adw.small
                color: opt.chosen ? Adw.toggleOn : hit.containsMouse ? Adw.hover : "transparent"

                GText {
                    id: label
                    anchors.centerIn: parent
                    text: opt.modelData[1]
                    font.weight: opt.chosen ? Font.DemiBold : Font.Normal
                }

                MouseArea {
                    id: hit
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: seg.picked(opt.modelData[0])
                }
            }
        }
    }
}
