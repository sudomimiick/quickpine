import QtQuick
import qs.common
import qs.widgets

// The list a combo row opens (Adwaita's popover), over the whole window.
// show(anchor, options, current, onPick); a click outside or Esc closes it.
// A long list scrolls.
Item {
    id: menu

    property var options: []
    property var current
    property var onPick: null
    property real px: 0
    property real py: 0

    visible: false
    focus: visible

    function show(anchor, options, current, onPick) {
        menu.options = options;
        menu.current = current;
        menu.onPick = onPick;
        const p = anchor.mapToItem(menu, anchor.width, anchor.height);
        flick.contentY = 0;
        const h = Math.min(list.implicitHeight + Theme.rem(0.8), menu.height - Adw.pad * 2);
        menu.px = Math.max(Adw.pad, Math.min(menu.width - box.width - Adw.pad, p.x - box.width));
        menu.py = p.y + Theme.rem(0.3) + h > menu.height - Adw.pad ? Math.max(Adw.pad, p.y - anchor.height - h - Theme.rem(0.3)) : p.y + Theme.rem(0.3);
        menu.visible = true;
        menu.forceActiveFocus();
    }

    function close() {
        menu.visible = false;
    }

    Keys.onEscapePressed: menu.close()

    MouseArea {
        anchors.fill: parent
        onClicked: menu.close()
        onWheel: menu.close()
    }

    Rectangle {
        id: box
        x: menu.px
        y: menu.py
        width: Math.max(Theme.rem(12), list.implicitWidth + Theme.rem(0.8))
        height: Math.min(list.implicitHeight + Theme.rem(0.8), menu.height - Adw.pad * 2)
        radius: Adw.radius
        color: Adw.popover
        border.width: 1
        border.color: Adw.line

        // clicks inside stay inside, and so does the wheel (the backdrop
        // would close it)
        MouseArea {
            anchors.fill: parent
            onWheel: wheel => wheel.accepted = true
        }

        Flickable {
            id: flick
            anchors.fill: parent
            anchors.margins: Theme.rem(0.4)
            contentHeight: list.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            Scroller {
                view: flick
                color: Adw.dim
            }

            Column {
                id: list
                width: flick.width

                Repeater {
                    model: menu.options

                    Rectangle {
                        id: item
                        required property var modelData
                        readonly property bool chosen: String(menu.current) === String(item.modelData[0])
                        width: list.width
                        implicitWidth: label.implicitWidth + check.width + Adw.pad * 3
                        height: Theme.rem(2.7)
                        radius: Adw.small
                        color: hit.containsMouse ? Adw.popoverHover : "transparent"

                        GText {
                            id: label
                            x: Adw.pad * 0.8
                            anchors.verticalCenter: parent.verticalCenter
                            text: item.modelData[1]
                        }
                        Glyph {
                            id: check
                            anchors.right: parent.right
                            anchors.rightMargin: Adw.pad * 0.8
                            anchors.verticalCenter: parent.verticalCenter
                            visible: item.chosen
                            text: "󰄬"
                            font.pixelSize: Adw.body
                        }
                        MouseArea {
                            id: hit
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const f = menu.onPick;
                                menu.close();
                                if (f)
                                    f(item.modelData[0]);
                            }
                        }
                    }
                }
            }
        }
    }
}
