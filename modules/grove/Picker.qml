import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import qs.common
import qs.widgets

// Choosing a folder (or a picture) in Grove: a small dialog over the window,
// GNOME-style. Click a folder to go in, Up to go back; "Choose this folder"
// takes the one you're in. With a file to pick, click it and Choose (or
// double-click it).
//
//   picker.choose(start, { file: true, filters: ["*.png", …], title }, path => …)
Item {
    id: picker

    property string folder: ""            // where we are, an absolute path
    property bool wantFile: false
    property var filters: []
    property string title: ""
    property string selected: ""          // a file clicked (wantFile)
    property var onChosen: null

    readonly property string home: String(Quickshell.env("HOME") ?? "")

    visible: false
    focus: visible

    function choose(start, opts, onChosen) {
        let p = String(start ?? "").replace(/^~(?=\/|$)/, picker.home);
        picker.wantFile = !!opts?.file;
        picker.filters = opts?.filters ?? [];
        picker.title = opts?.title ?? (picker.wantFile ? "Choose a file" : "Choose a folder");
        picker.onChosen = onChosen;
        picker.selected = "";
        // a file: start in its folder; nothing: start at home
        if (picker.wantFile && p)
            p = p.replace(/\/[^/]*$/, "");
        picker.folder = p || picker.home;
        picker.visible = true;
        picker.forceActiveFocus();
    }

    function close() {
        picker.visible = false;
    }

    function done(path) {
        const f = picker.onChosen;
        picker.close();
        // under home: written as ~/… (as Config.qml's paths are)
        const p = path.startsWith(picker.home + "/") ? "~" + path.slice(picker.home.length) : path;
        if (f)
            f(p);
    }

    function up() {
        if (picker.folder !== "/")
            picker.folder = picker.folder.replace(/\/[^/]*$/, "") || "/";
        picker.selected = "";
    }

    function pretty(p) {
        return p === picker.home ? "Home" : p.startsWith(picker.home + "/") ? "~" + p.slice(picker.home.length) : p;
    }

    Keys.onEscapePressed: picker.close()
    Keys.onPressed: event => {
        if (event.key === Qt.Key_Backspace) {
            picker.up();
            event.accepted = true;
        }
    }

    FolderListModel {
        id: files
        folder: "file://" + picker.folder.split("/").map(s => encodeURIComponent(s)).join("/")
        showDirs: true
        showFiles: picker.wantFile
        showDirsFirst: true
        showDotAndDotDot: false
        showHidden: false
        nameFilters: picker.filters
        sortCaseSensitive: false
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.alpha("#000000", 0.45)
        MouseArea {
            anchors.fill: parent
            onClicked: picker.close()
        }
    }

    Rectangle {
        id: box
        anchors.centerIn: parent
        width: Math.min(parent.width - Adw.pad * 4, Theme.rem(44))
        height: Math.min(parent.height - Adw.pad * 4, Theme.rem(38))
        radius: Adw.radius
        color: Adw.window
        border.width: 1
        border.color: Adw.line

        MouseArea {
            anchors.fill: parent
        }

        GText {
            id: heading
            width: parent.width
            height: Adw.header
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: picker.title
            font.weight: Font.Bold
        }

        // where we are
        Row {
            id: path
            anchors.top: heading.bottom
            x: Adw.pad
            width: parent.width - Adw.pad * 2
            spacing: Theme.rem(0.4)

            GroveButton {
                glyph: "󰁝"
                enabled: picker.folder !== "/"
                onClicked: picker.up()
            }
            GroveButton {
                glyph: "󰚡"
                onClicked: {
                    picker.folder = picker.home;
                    picker.selected = "";
                }
            }
            Rectangle {
                width: path.width - x
                height: Theme.rem(2.6)
                radius: Adw.small
                color: Adw.field
                GText {
                    anchors.fill: parent
                    anchors.leftMargin: Adw.pad * 0.8
                    anchors.rightMargin: Adw.pad * 0.8
                    verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideLeft
                    text: picker.pretty(picker.folder)
                }
            }
        }

        // what's in it
        Rectangle {
            id: listBox
            anchors.top: path.bottom
            anchors.topMargin: Adw.pad
            anchors.bottom: footer.top
            anchors.bottomMargin: Adw.pad
            x: Adw.pad
            width: parent.width - Adw.pad * 2
            radius: Adw.radius
            color: Adw.card
            border.width: 1
            border.color: Adw.line
            clip: true

            ListView {
                id: list
                anchors.fill: parent
                anchors.margins: 1
                model: files
                boundsBehavior: Flickable.StopAtBounds

                Scroller {
                    view: list
                    color: Adw.dim
                }

                delegate: Rectangle {
                    id: entry
                    required property string fileName
                    required property string filePath
                    required property bool fileIsDir
                    required property int index
                    width: list.width
                    height: Theme.rem(3)
                    color: picker.selected === entry.filePath ? Adw.selected : hit.containsMouse ? Adw.cardHover : "transparent"

                    Rectangle {
                        visible: entry.index > 0
                        width: parent.width
                        height: 1
                        color: Adw.line
                    }
                    Glyph {
                        id: icon
                        x: Adw.pad
                        anchors.verticalCenter: parent.verticalCenter
                        width: Theme.rem(1.5)
                        text: entry.fileIsDir ? "󰉖" : "󰺰"
                        color: entry.fileIsDir ? Adw.accent : Adw.dim
                    }
                    GText {
                        anchors.left: icon.right
                        anchors.leftMargin: Adw.pad * 0.8
                        anchors.right: parent.right
                        anchors.rightMargin: Adw.pad
                        anchors.verticalCenter: parent.verticalCenter
                        elide: Text.ElideRight
                        text: entry.fileName
                    }
                    MouseArea {
                        id: hit
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (entry.fileIsDir) {
                                picker.folder = entry.filePath;
                                picker.selected = "";
                            } else {
                                picker.selected = entry.filePath;
                            }
                        }
                        onDoubleClicked: {
                            if (!entry.fileIsDir)
                                picker.done(entry.filePath);
                        }
                    }
                }
            }

            GText {
                anchors.centerIn: parent
                visible: files.count === 0 && files.status === FolderListModel.Ready
                text: picker.wantFile ? "No folders or pictures here" : "No folders inside this one"
                color: Adw.dim
            }
        }

        Row {
            id: footer
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Adw.pad
            anchors.right: parent.right
            anchors.rightMargin: Adw.pad
            spacing: Theme.rem(0.5)

            GroveButton {
                label: "Cancel"
                onClicked: picker.close()
            }
            GroveButton {
                suggested: true
                label: picker.wantFile ? "Choose" : "Choose this folder"
                enabled: picker.wantFile ? picker.selected !== "" : true
                onClicked: picker.done(picker.wantFile ? picker.selected : picker.folder)
            }
        }
    }

    // a new folder: back to the top of the list
    onFolderChanged: list.positionViewAtBeginning()
}
