import QtQuick
import qs.common

// A group of rows (Adwaita's PreferencesGroup): a bold title and an optional
// description above a rounded list.
Column {
    id: group

    property string title: ""
    property string description: ""
    default property alias rows: list.data

    spacing: Theme.rem(0.7)

    Column {
        width: parent.width
        visible: group.title !== "" || group.description !== ""
        spacing: Theme.rem(0.2)

        GText {
            visible: group.title !== ""
            text: group.title
            font.pixelSize: Adw.heading
            font.weight: Font.Bold
        }
        GText {
            width: parent.width
            visible: group.description !== ""
            text: group.description
            wrapMode: Text.Wrap
            color: Adw.dim
            font.pixelSize: Adw.caption
        }
    }

    Rectangle {
        width: parent.width
        height: list.implicitHeight
        radius: Adw.radius
        color: Adw.card
        clip: true
        // a faint edge, as Adwaita's cards have
        border.width: 1
        border.color: Adw.line

        Column {
            id: list
            width: parent.width
        }
    }
}
