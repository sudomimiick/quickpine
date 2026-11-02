import QtQuick
import Quickshell
import qs.common
import qs.widgets

// A tray app's right-click menu, drawn by the shell: the app's own entries
// (submenus open in place, with Back), then Close, which ends the app.
//   open(item, x, y) — x, y in the bar window
PopupWindow {
    id: menu

    property var item: null            // the SystemTrayItem
    property var stack: []             // submenus opened, innermost last
    readonly property var handle: menu.stack.length ? menu.stack[menu.stack.length - 1] : (menu.item?.menu ?? null)

    function open(item, x, y) {
        menu.item = item;
        menu.stack = [];
        menu.anchor.rect.x = Math.round(x - Theme.rem(1));
        menu.anchor.rect.y = Math.round(y);
        menu.visible = true;
    }

    function closeApp() {
        const id = String(menu.item?.id ?? "");
        menu.visible = false;
        if (id)
            Quickshell.execDetached(["sh", Quickshell.shellPath("scripts/tray-close.sh"), id]);
    }

    // DBus menus mark keyboard accelerators with "_" ("_Quit"); "__" is a real one
    function label(t) {
        return String(t ?? "").replace(/__/g, "\u0001").replace(/_/g, "").replace(/\u0001/g, "_");
    }

    grabFocus: true
    color: "transparent"
    implicitWidth: Theme.rem(16 * Theme.ui.k)
    implicitHeight: box.implicitHeight

    QsMenuOpener {
        id: opener
        menu: menu.handle
    }

    Rectangle {
        id: box
        width: parent.width
        implicitHeight: col.implicitHeight + Theme.space.xs * 2
        radius: Theme.radius.md
        color: Theme.colors.base
        border.width: 1
        border.color: Theme.colors.border

        Column {
            id: col
            x: Theme.space.xs
            y: Theme.space.xs
            width: parent.width - Theme.space.xs * 2

            // back out of a submenu
            MenuLine {
                visible: menu.stack.length > 0
                text: "‹  Back"
                dim: true
                onPicked: menu.stack = menu.stack.slice(0, -1)
            }

            Repeater {
                model: opener.children

                Item {
                    id: slot
                    required property var modelData
                    width: col.width
                    height: slot.modelData.isSeparator ? Theme.rem(0.7) : line.height

                    Rectangle {
                        visible: slot.modelData.isSeparator
                        anchors.centerIn: parent
                        width: parent.width - Theme.space.sm * 2
                        height: 1
                        color: Theme.colors.border
                    }

                    MenuLine {
                        id: line
                        visible: !slot.modelData.isSeparator
                        text: menu.label(slot.modelData.text)
                        enabled: slot.modelData.enabled
                        checked: slot.modelData.buttonType !== QsMenuButtonType.None && slot.modelData.checkState === Qt.Checked
                        more: slot.modelData.hasChildren
                        onPicked: {
                            const e = slot.modelData;
                            if (e.hasChildren) {
                                menu.stack = menu.stack.concat([e]);
                            } else {
                                e.triggered();
                                menu.visible = false;
                            }
                        }
                    }
                }
            }

            Rectangle {
                width: col.width
                height: Theme.rem(0.7)
                color: "transparent"
                visible: opener.children.values.length > 0
                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width - Theme.space.sm * 2
                    height: 1
                    color: Theme.colors.border
                }
            }

            // end the app
            MenuLine {
                text: "󰅖  Close " + (menu.item?.title || menu.item?.id || "")
                danger: true
                onPicked: menu.closeApp()
            }
        }
    }

    component MenuLine: Rectangle {
        id: ml
        property string text: ""
        property bool checked: false
        property bool more: false
        property bool dim: false
        property bool danger: false
        signal picked

        // (an inline component can't see this file's ids: sized by its parent)
        width: parent ? parent.width : 0
        height: Theme.rem(2.2 * Theme.ui.k)
        radius: Theme.radius.sm
        opacity: ml.enabled ? 1 : 0.4
        color: mlHit.containsMouse && ml.enabled ? (ml.danger ? Theme.alpha(Theme.colors.critical, 0.14) : Theme.colors.surface) : "transparent"

        StyledText {
            x: Theme.space.sm
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - Theme.space.sm * 2 - Theme.rem(1.5)
            elide: Text.ElideRight
            text: ml.text
            color: ml.danger ? Theme.colors.critical : ml.dim ? Theme.colors.subtext : Theme.colors.text
            font.pixelSize: Theme.ui.text
        }
        StyledText {
            anchors.right: parent.right
            anchors.rightMargin: Theme.space.sm
            anchors.verticalCenter: parent.verticalCenter
            text: ml.more ? "›" : ml.checked ? "󰄬" : ""
            color: Theme.colors.subtext
            font.pixelSize: Theme.ui.text
        }
        MouseArea {
            id: mlHit
            anchors.fill: parent
            hoverEnabled: true
            enabled: ml.enabled
            cursorShape: Qt.PointingHandCursor
            onClicked: ml.picked()
        }
    }
}
