import QtQuick
import qs.common
import qs.services
import qs.widgets

// What's playing, in a small pill beside the app name: shows while something
// plays, and for a while after it pauses (Config.bar.mediaRecent).
//   click → play / pause · right click → next · middle click → previous
//   scroll → next / previous
Rectangle {
    id: pill

    property real maxWidth: Theme.rem(18 * Theme.ui.k)

    visible: Media.shown
    implicitWidth: Math.min(pill.maxWidth, row.implicitWidth + Theme.rem(1.1))
    implicitHeight: Theme.rem(1.6 * Theme.ui.k)
    radius: height / 2
    color: hit.containsMouse ? Theme.colors.raised : Theme.alpha(Theme.colors.text, 0.06)
    border.width: 1
    border.color: Theme.colors.border
    clip: true

    Behavior on color {
        ColorAnimation { duration: Theme.anim.fast }
    }

    Row {
        id: row
        x: Theme.rem(0.55)
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.rem(0.4)

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: Media.player?.isPlaying ? "󰏤" : "󰐊"
            color: Media.player?.isPlaying ? Theme.colors.accent : Theme.colors.subtext
            font.pixelSize: Theme.ui.small * 1.15
        }
        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, pill.maxWidth - Theme.rem(2.6))
            elide: Text.ElideRight
            text: Media.label
            color: Media.player?.isPlaying ? Theme.colors.text : Theme.colors.subtext
            font.pixelSize: Theme.ui.small
        }
    }

    MouseArea {
        id: hit

        property real wheelAcc: 0

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: event => {
            if (event.button === Qt.RightButton)
                Media.next();
            else if (event.button === Qt.MiddleButton)
                Media.previous();
            else
                Media.toggle();
        }
        onWheel: event => {
            wheelAcc += event.angleDelta.y || -event.angleDelta.x;
            if (Math.abs(wheelAcc) >= 120) {
                if (wheelAcc < 0)
                    Media.next();
                else
                    Media.previous();
                wheelAcc = 0;
            }
        }
    }
}
