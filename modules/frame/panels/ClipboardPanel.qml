import QtQuick
import qs.common
import qs.services
import qs.widgets

// Clipboard history (like KDE's): what you've copied, newest first. Click one
// to copy it again (it moves to the top); the bin on the right removes it.
Item {
    id: panel

    implicitWidth: Theme.rem(24 * Theme.ui.k)
    implicitHeight: col.implicitHeight

    Column {
        id: col
        width: parent.width
        spacing: Theme.space.sm

        Heading {
            text: "Clipboard"
            note: Clipboard.items.length ? String(Clipboard.items.length) : ""

            ChipButton {
                anchors.verticalCenter: parent.verticalCenter
                visible: Clipboard.items.length > 0
                text: "Clear all"
                onClicked: Clipboard.wipe()
            }
        }

        Hint {
            visible: Clipboard.missing
            text: "Clipboard history needs cliphist: sudo pacman -S cliphist wl-clipboard (then restart the shell)."
        }
        Hint {
            visible: !Config.bar.clipboard
            text: "Clipboard history is off (Grove → Bar), so new copies aren't kept."
        }
        StyledText {
            visible: !Clipboard.missing && Clipboard.items.length === 0
            width: parent.width
            topPadding: Theme.space.sm
            bottomPadding: Theme.space.sm
            horizontalAlignment: Text.AlignHCenter
            text: Clipboard.loading ? "…" : "Nothing copied yet"
            color: Theme.colors.subtext
            font.pixelSize: Theme.ui.text
        }

        Flickable {
            id: scroll
            width: parent.width
            height: Math.min(contentHeight, Theme.rem(26 * Theme.ui.k))
            contentHeight: list.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            visible: Clipboard.items.length > 0

            Scroller {
                view: scroll
            }

            Column {
                id: list
                width: parent.width
                spacing: Theme.rem(0.15)

                Repeater {
                    model: Clipboard.items

                    Rectangle {
                        id: entry
                        required property var modelData
                        required property int index
                        readonly property bool picture: entry.modelData.image !== ""

                        width: list.width
                        height: entry.picture ? Theme.rem(4.2 * Theme.ui.k) : Math.max(Theme.rem(2.4 * Theme.ui.k), label.implicitHeight + Theme.rem(0.9))
                        radius: Theme.radius.md
                        // the first one is what's on the clipboard now
                        color: entry.index === 0 ? Theme.alpha(Theme.colors.accent, 0.12) : hit.containsMouse ? Theme.colors.surface : "transparent"

                        MouseArea {
                            id: hit
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Clipboard.copy(entry.modelData)
                        }

                        Image {
                            id: thumb
                            visible: entry.picture
                            x: Theme.space.sm
                            anchors.verticalCenter: parent.verticalCenter
                            width: visible ? Theme.rem(5.5 * Theme.ui.k) : 0
                            height: Theme.rem(3.4 * Theme.ui.k)
                            source: entry.picture ? "file://" + entry.modelData.image : ""
                            sourceSize.width: width * 2
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                        }

                        StyledText {
                            id: label
                            anchors.left: thumb.visible ? thumb.right : parent.left
                            anchors.leftMargin: Theme.space.sm
                            anchors.right: bin.left
                            anchors.rightMargin: Theme.space.xs
                            anchors.verticalCenter: parent.verticalCenter
                            text: entry.picture ? Clipboard.imageLabel(entry.modelData.text) : entry.modelData.text.replace(/\s+/g, " ").trim()
                            maximumLineCount: 2
                            wrapMode: Text.WrapAnywhere
                            elide: Text.ElideRight
                            color: entry.index === 0 ? Theme.colors.text : Theme.alpha(Theme.colors.text, 0.86)
                            font.pixelSize: Theme.ui.small
                        }

                        // remove it
                        Rectangle {
                            id: bin
                            anchors.right: parent.right
                            anchors.rightMargin: Theme.space.xs
                            anchors.verticalCenter: parent.verticalCenter
                            width: Theme.rem(1.7 * Theme.ui.k)
                            height: width
                            radius: Theme.radius.sm
                            opacity: hit.containsMouse || binHit.containsMouse ? 1 : 0
                            color: binHit.containsMouse ? Theme.alpha(Theme.colors.critical, 0.16) : "transparent"

                            StyledText {
                                anchors.centerIn: parent
                                text: "󰧧"
                                color: binHit.containsMouse ? Theme.colors.critical : Theme.colors.subtext
                                font.pixelSize: Theme.ui.small * 1.2
                            }
                            MouseArea {
                                id: binHit
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Clipboard.remove(entry.modelData)
                            }
                        }
                    }
                }
            }
        }
    }
}
