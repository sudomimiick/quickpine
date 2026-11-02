import QtQuick
import qs.common

// One row in a list (Adwaita's ActionRow): title and an optional dimmer
// subtitle on the left, the control (`suffix`) on the right, a hairline above
// unless it's the first. `activatable` rows highlight on hover and send
// `activated` when clicked anywhere. A changed setting gets a small "back to
// default" button while hovered.
Item {
    id: row

    property string title: ""
    property string subtitle: ""
    property bool first: false
    property bool activatable: false
    property bool changed: false          // differs from the default: offer a reset
    property bool dim: false              // not in use right now (greyed)
    default property alias suffix: suffixRow.data
    signal activated
    signal resetRequested

    implicitHeight: Math.max(Adw.rowH, texts.implicitHeight + Adw.pad * 1.5)
    opacity: row.dim ? 0.5 : 1

    Rectangle {
        anchors.fill: parent
        color: row.activatable && hover.hovered ? Adw.cardHover : "transparent"
    }

    Rectangle {
        visible: !row.first
        width: parent.width
        height: 1
        color: Adw.line
    }

    HoverHandler {
        id: hover
    }

    MouseArea {
        anchors.fill: parent
        enabled: row.activatable && !row.dim
        cursorShape: Qt.PointingHandCursor
        onClicked: row.activated()
    }

    Column {
        id: texts
        anchors.left: parent.left
        anchors.leftMargin: Adw.pad
        anchors.right: reset.visible ? reset.left : suffixRow.left
        anchors.rightMargin: Adw.pad
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.rem(0.15)

        GText {
            width: parent.width
            text: row.title
            wrapMode: Text.Wrap
        }
        GText {
            width: parent.width
            visible: row.subtitle !== ""
            text: row.subtitle
            wrapMode: Text.Wrap
            color: Adw.dim
            font.pixelSize: Adw.caption
        }
    }

    GroveButton {
        id: reset
        anchors.right: suffixRow.left
        anchors.rightMargin: Theme.rem(0.3)
        anchors.verticalCenter: parent.verticalCenter
        visible: row.changed && hover.hovered && !row.dim
        flat: true
        circular: true
        glyph: "󰦛"
        onClicked: row.resetRequested()
    }

    Row {
        id: suffixRow
        anchors.right: parent.right
        anchors.rightMargin: Adw.pad
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.rem(0.5)
        enabled: !row.dim
    }
}
