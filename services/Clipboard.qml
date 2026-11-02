pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.common

// Clipboard history, like KDE's: everything you copy is kept (by cliphist;
// sudo pacman -S cliphist wl-clipboard), and the clipboard panel on the bar
// lists it. Click one to copy it again (it moves to the top); the bin removes
// it. Turning Config.bar.clipboard off stops keeping new copies too.
//   qs ipc call clipboard wipe
Singleton {
    id: root

    property var items: []             // [{ id, text, image }] newest first
    property bool missing: false       // cliphist isn't installed
    property bool loading: false
    readonly property string cache: Quickshell.cachePath("clipboard")

    property var pending: []

    function refresh() {
        if (lister.running) {
            again.restart();
            return;
        }
        root.loading = true;
        root.pending = [];
        lister.running = true;
    }

    function take(line) {
        const f = line.split("\t");
        if (f[0] === "X") {
            root.missing = true;
        } else if (f[0] === "I" && f[1]) {
            root.pending.push({ id: f[1], text: f.slice(2).join("\t"), image: "" });
        } else if (f[0] === "P" && f[1]) {
            root.pending.push({ id: f[1], text: f.slice(3).join("\t"), image: f[2] });
        } else if (f[0] === "E") {
            root.missing = false;
            root.items = root.pending;
            root.pending = [];
        }
    }

    function copy(item) {
        Quickshell.execDetached(["sh", Quickshell.shellPath("scripts/clipboard.sh"), "copy", item.id]);
        // the copy comes back through the watcher at the top
        again.restart();
    }

    function remove(item) {
        root.items = root.items.filter(i => i.id !== item.id);
        Quickshell.execDetached(["sh", Quickshell.shellPath("scripts/clipboard.sh"), "delete", item.id]);
        again.restart();
    }

    function wipe() {
        root.items = [];
        Quickshell.execDetached(["sh", Quickshell.shellPath("scripts/clipboard.sh"), "wipe"]);
    }

    // "[[ binary data 23 KiB png 800x600 ]]" → "Picture · PNG 800×600 · 23 KiB"
    function imageLabel(text) {
        const m = String(text).match(/binary data\s+([\d.]+\s*\w+)\s+(\w+)(?:\s+(\d+)x(\d+))?/);
        if (!m)
            return "Picture";
        return "Picture · " + m[2].toUpperCase() + (m[3] ? ` ${m[3]}×${m[4]}` : "") + " · " + m[1];
    }

    Process {
        id: lister
        command: ["sh", Quickshell.shellPath("scripts/clipboard.sh"), "list", root.cache, "100"]
        stdout: SplitParser {
            onRead: line => root.take(line)
        }
        onExited: root.loading = false
    }

    Timer {
        id: again
        interval: 350
        onTriggered: root.refresh()
    }

    // keep every copy: text, and pictures
    Process {
        running: Config.bar.clipboard
        command: ["wl-paste", "--type", "text", "--watch", "cliphist", "store"]
    }
    Process {
        running: Config.bar.clipboard
        command: ["wl-paste", "--type", "image", "--watch", "cliphist", "store"]
    }

    // the panel opening: read it fresh
    Connections {
        target: Drawers
        function onCurrentChanged() {
            if (Drawers.current === "clipboard")
                root.refresh();
        }
    }

    GlobalShortcut {
        name: "clipboard"
        description: "Open or close the clipboard history"
        onPressed: Drawers.toggle("clipboard", "", -1)
    }

    IpcHandler {
        target: "clipboard"

        function wipe(): void {
            root.wipe();
        }
        function toggle(): void {
            Drawers.toggle("clipboard", "", -1);
        }
    }
}
