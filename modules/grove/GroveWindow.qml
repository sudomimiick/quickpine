import QtQuick
import Quickshell
import qs.common
import qs.services
import qs.widgets

// Grove, the settings app, laid out like GNOME Settings: the pages on the
// left (with a search), the page on the right as a few short lists, its
// title on top. Changes apply at once; Ctrl+Z (or Undo on the note at the
// bottom) takes them back. A normal window: Hyprland floats and centres it
// (see hypr/quickshell.lua). It only exists while it's open.
//
//   Ctrl+F search · Ctrl+Z undo · Ctrl+W close
Scope {
    LazyLoader {
        active: Grove.shown

        FloatingWindow {
            id: win

            readonly property var page: pages.list.find(p => p.id === Grove.page) ?? pages.list[0]
            property string query: ""

            // every word of the search somewhere on the page
            function matches(p, q) {
                const words = q.toLowerCase().split(/\s+/).filter(w => w);
                if (!words.length)
                    return true;
                let hay = [p.title, p.keywords].join(" ");
                for (const g of p.groups) {
                    hay += " " + (g.title ?? "") + " " + (g.description ?? "");
                    for (const r of g.rows)
                        hay += " " + (r.title ?? "") + " " + (r.subtitle ?? "");
                }
                hay = hay.toLowerCase();
                return words.every(w => hay.indexOf(w) >= 0);
            }

            title: win.page.title + " — Grove"
            color: Adw.window
            implicitWidth: 1000
            implicitHeight: 700
            minimumSize: Qt.size(760, 500)

            onClosed: Grove.close()

            Pages {
                id: pages
            }

            Item {
                anchors.fill: parent

                Shortcut {
                    sequence: "Ctrl+F"
                    onActivated: search.input.forceActiveFocus()
                }
                Shortcut {
                    sequence: "Ctrl+Z"
                    onActivated: Grove.undo()
                }
                Shortcut {
                    sequence: "Ctrl+W"
                    onActivated: Grove.close()
                }

                // ── the pages ───────────────────────────────────────────────
                Rectangle {
                    id: side
                    width: Adw.sidebarW
                    height: parent.height
                    color: Adw.sidebar

                    Row {
                        id: brand
                        x: Adw.pad * 1.4
                        height: Adw.header
                        spacing: Adw.pad * 0.7

                        Image {
                            anchors.verticalCenter: parent.verticalCenter
                            width: Theme.rem(1.7)
                            height: width
                            sourceSize: Qt.size(width * 2, height * 2)
                            source: Quickshell.shellPath("assets/grove.svg")
                        }
                        GText {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Settings"
                            font.weight: Font.Bold
                        }
                    }

                    Field {
                        id: search
                        anchors.top: brand.bottom
                        x: Adw.pad
                        width: side.width - Adw.pad * 2
                        placeholder: "⌕  Search"
                        onTyped: t => win.query = t
                        // Enter opens the first page that matches
                        onAccepted: {
                            const hit = pages.list.find(p => win.matches(p, win.query));
                            if (hit)
                                Grove.page = hit.id;
                        }
                    }

                    Flickable {
                        id: sideFlick
                        anchors.top: search.bottom
                        anchors.topMargin: Adw.pad
                        anchors.bottom: parent.bottom
                        width: side.width
                        contentHeight: list.implicitHeight + Adw.pad
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        Scroller {
                            view: sideFlick
                            color: Adw.dim
                        }

                        Column {
                            id: list
                            x: Adw.pad * 0.6
                            width: parent.width - Adw.pad * 1.2
                            spacing: Theme.rem(0.15)

                            Repeater {
                                model: pages.sections

                                Column {
                                    id: section
                                    required property var modelData
                                    required property int index
                                    readonly property var shown: section.modelData.map(id => pages.list.find(p => p.id === id))
                                        .filter(p => p && win.matches(p, win.query))
                                    width: list.width
                                    spacing: Theme.rem(0.15)
                                    visible: section.shown.length > 0
                                    topPadding: section.index > 0 ? Adw.pad * 0.6 : 0

                                    Repeater {
                                        model: section.shown

                                        Rectangle {
                                            id: entry
                                            required property var modelData
                                            readonly property bool current: Grove.page === entry.modelData.id
                                            width: section.width
                                            height: Theme.rem(3)
                                            radius: Adw.small
                                            color: entry.current ? Adw.selected : hit.containsMouse ? Adw.hover : "transparent"

                                            Glyph {
                                                id: icon
                                                x: Adw.pad * 0.8
                                                anchors.verticalCenter: parent.verticalCenter
                                                width: Theme.rem(1.5)
                                                text: entry.modelData.glyph
                                            }
                                            GText {
                                                anchors.left: icon.right
                                                anchors.leftMargin: Adw.pad * 0.8
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: entry.modelData.title
                                            }
                                            MouseArea {
                                                id: hit
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: Grove.page = entry.modelData.id
                                            }
                                        }
                                    }
                                }
                            }

                            GText {
                                x: Adw.pad
                                topPadding: Adw.pad
                                visible: !pages.list.some(p => win.matches(p, win.query))
                                text: "No results"
                                color: Adw.dim
                            }
                        }
                    }
                }

                // ── the page ────────────────────────────────────────────────
                Item {
                    id: main
                    anchors.left: side.right
                    anchors.right: parent.right
                    height: parent.height

                    // the header bar: just the page's name, centred
                    GText {
                        id: heading
                        width: parent.width
                        height: Adw.header
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        text: win.page.title
                        font.weight: Font.Bold
                    }

                    Flickable {
                        id: flick
                        anchors.top: heading.bottom
                        anchors.bottom: parent.bottom
                        width: parent.width
                        contentHeight: groups.implicitHeight + Adw.gap * 2 + Theme.rem(4)
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        Scroller {
                            view: flick
                            color: Adw.dim
                        }

                        Connections {
                            target: Grove
                            function onPageChanged() {
                                flick.contentY = 0;
                            }
                        }

                        Column {
                            id: groups
                            // Adwaita's clamp: never wider than ~600 px, centred
                            width: Math.min(main.width - Adw.pad * 4, Adw.clamp)
                            x: (main.width - width) / 2
                            y: Adw.pad
                            spacing: Adw.gap

                            Repeater {
                                model: win.page.groups

                                PrefGroup {
                                    id: group
                                    required property var modelData
                                    width: groups.width
                                    title: group.modelData.title ?? ""
                                    description: group.modelData.description ?? ""

                                    Repeater {
                                        model: group.modelData.rows

                                        PrefItem {
                                            required property var modelData
                                            required property int index
                                            width: groups.width
                                            spec: modelData
                                            first: index === 0
                                            menu: popover
                                            picker: chooser
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Toast {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: Adw.pad * 1.5
                    }
                }

                Menu {
                    id: popover
                    anchors.fill: parent
                }

                Picker {
                    id: chooser
                    anchors.fill: parent
                }
            }
        }
    }
}
