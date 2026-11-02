import QtQuick
import qs.common
import qs.widgets

// A square toolbar button with a glyph. Hovering it sends its label (shown in
// the status line); `checked` tints it lavender.
Rectangle {
    id: btn

    property string glyph: ""
    property string label: ""
    property bool checked: false
    signal clicked
    signal hinted(string text)

    width: Theme.rem(2.2)
    height: width
    radius: Theme.radius.md
    opacity: enabled ? 1 : 0.35
    color: btn.checked ? Theme.alpha(Theme.colors.accent, 0.18) : hit.containsMouse ? Theme.colors.raised : "transparent"

    StyledText {
        anchors.centerIn: parent
        text: btn.glyph
        color: btn.checked ? Theme.colors.accent : Theme.colors.text
        font.pixelSize: Theme.rem(1.15)
    }

    MouseArea {
        id: hit
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: btn.clicked()
        onContainsMouseChanged: btn.hinted(containsMouse ? btn.label : "")
    }
}
