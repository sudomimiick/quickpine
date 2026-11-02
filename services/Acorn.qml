pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.common

// Acorn, Pinecone's screenshot editor (modules/acorn). Click a screenshot's
// notification and it opens there: crop, blur, pixelate, arrows, lines, boxes,
// circles, pen, highlighter, text and numbered steps; undo and redo; copy and
// save. The picture itself isn't touched until you save.
//
//   qs ipc call acorn open ~/Pictures/Screenshots/Screenshot_….png
//   qs ipc call acorn close
Singleton {
    id: root

    property string file: ""     // the picture being edited
    property bool shown: false
    property int opened: 0       // bumps on every open: the editor starts fresh

    readonly property string home: String(Quickshell.env("HOME") ?? "")
    readonly property string saveDir: Screenshot.directory
    readonly property string scratchDir: Screenshot.scratchDir

    function open(path) {
        const p = String(path ?? "").replace(/^file:\/\//, "").replace(/^~(?=\/|$)/, root.home);
        if (!p)
            return;
        Quickshell.execDetached(["mkdir", "-p", root.saveDir, root.scratchDir]);
        root.file = p;
        root.opened += 1;
        root.shown = true;
    }

    function close() {
        root.shown = false;
    }

    // Save writes into the Screenshots folder: a copy-only shot (kept in a temp
    // folder) moves in under its own name; one already there is updated.
    function savePath() {
        if (root.file.startsWith(root.saveDir + "/"))
            return root.file;
        return root.saveDir + "/" + root.file.split("/").pop();
    }

    // Copy goes through a temp file (wl-copy reads it)
    function copyPath() {
        return root.scratchDir + "/acorn-" + Qt.formatDateTime(new Date(), "yyyyMMdd_HHmmss") + ".png";
    }

    function pretty(path) {
        return String(path).startsWith(root.home + "/") ? "~" + String(path).slice(root.home.length) : String(path);
    }

    IpcHandler {
        target: "acorn"

        function open(path: string): void {
            root.open(path);
        }
        function close(): void {
            root.close();
        }
    }
}
