pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.common
import qs.services
import qs.widgets

// Acorn's editor: the toolbar, the picture with its marks, the status line.
// Marks are kept as a list in the picture's own pixels (Mark.qml draws them);
// Copy and Save render the part in view at full size. See AcornWindow.qml for
// the keys.
FocusScope {
    id: ed

    focus: true

    // ── the picture ─────────────────────────────────────────────────────
    readonly property real imgW: shot.implicitWidth
    readonly property real imgH: shot.implicitHeight
    readonly property bool loaded: shot.status === Image.Ready && imgW > 0

    // ── what you're doing ───────────────────────────────────────────────
    property string tool: "arrow"
    property color ink: ed.inks[0]
    property int weight: 1                 // 0 thin · 1 medium · 2 thick
    readonly property var inks: ["#ef4444", "#f59e0b", "#facc15", "#22c55e", "#3b82f6", Theme.colors.accent, "#ffffff", "#111114"]

    property var marks: []                 // what's on the picture, oldest first
    property var history: []               // what Undo takes back: { type: "add" } or { type: "crop", prev }
    property var future: []                // what Redo puts back
    property rect crop: Qt.rect(0, 0, 0, 0)
    property var draft: null               // the mark being drawn
    property var cropDraft: null           // { x1, y1, x2, y2 } while dragging a crop
    property var typing: null              // { x, y } while writing text
    property bool dirty: false             // edited since the last copy or save
    property bool leaving: false           // Esc once with unsaved edits
    property string toast: ""
    property string shotUrl: ""            // the picture, as a URL (cleared and set again to retry)
    property int tries: 0
    property string why: ""                // what's wrong with a picture that won't open
    property string hint: ""               // what the button under the mouse does

    // the whole picture while cropping; the cropped part otherwise
    readonly property rect view: ed.tool === "crop" || ed.crop.width <= 0 ? Qt.rect(0, 0, ed.imgW, ed.imgH) : ed.crop
    readonly property real fit: ed.loaded
        ? Math.min(1, (stage.width - Theme.rem(2)) / Math.max(1, ed.view.width), (stage.height - Theme.rem(2)) / Math.max(1, ed.view.height))
        : 1

    // sizes follow the picture, so a mark looks the same on any screen
    readonly property real unit: Math.max(2, Math.round(Math.max(ed.imgW, ed.imgH) / 700))
    function stroke() {
        return ed.unit * [1, 2, 4][ed.weight];
    }
    function textSize() {
        return ed.unit * [7, 10, 15][ed.weight];
    }
    function stepSize() {
        return ed.unit * [8, 11, 15][ed.weight];
    }

    readonly property var tools: [
        { id: "crop", glyph: "󰆞", label: "Crop", key: "C" },
        { id: "arrow", glyph: "󰁜", label: "Arrow", key: "A" },
        { id: "line", glyph: "󰕞", label: "Line", key: "L" },
        { id: "rect", glyph: "󰹟", label: "Box", key: "R" },
        { id: "ellipse", glyph: "󰺡", label: "Circle", key: "E" },
        { id: "pen", glyph: "󰏪", label: "Pen", key: "P" },
        { id: "marker", glyph: "󰙒", label: "Highlighter", key: "M" },
        { id: "text", glyph: "󰊄", label: "Text", key: "T" },
        { id: "number", glyph: "󰲠", label: "Numbered step", key: "N" },
        { id: "blur", glyph: "󰂵", label: "Blur", key: "B" },
        { id: "pixelate", glyph: "󰋁", label: "Pixelate", key: "X" }
    ]

    function urlFor(path) {
        return path ? "file://" + path.split("/").map(s => encodeURIComponent(s)).join("/") : "";
    }

    // (re)load the picture; a read that fails is tried a few more times, then
    // the reason is looked up and shown
    function load() {
        ed.why = "";
        ed.shotUrl = "";
        ed.shotUrl = ed.urlFor(Acorn.file);
    }

    function failed() {
        if (ed.tries < 3) {
            ed.tries += 1;
            retry.restart();
        } else {
            probe.running = true;
        }
    }

    function reset() {
        ed.tries = 0;
        ed.load();
        ed.marks = [];
        ed.history = [];
        ed.future = [];
        ed.crop = Qt.rect(0, 0, 0, 0);
        ed.draft = null;
        ed.cropDraft = null;
        ed.typing = null;
        ed.dirty = false;
        ed.leaving = false;
        ed.toast = "";
        ed.tool = "arrow";
        ed.forceActiveFocus();
    }

    function pick(t) {
        ed.commitText();
        ed.tool = t;
        ed.forceActiveFocus();
    }

    function add(m) {
        ed.marks = ed.marks.concat([m]);
        ed.history = ed.history.concat([{ type: "add" }]);
        ed.future = [];
        ed.dirty = true;
        ed.leaving = false;
    }

    // crops are kept as plain copies (a rect read from a property can stay tied to it)
    function plain(r) {
        return { x: r.x, y: r.y, width: r.width, height: r.height };
    }

    function setCrop(r) {
        ed.history = ed.history.concat([{ type: "crop", prev: ed.plain(ed.crop) }]);
        ed.crop = Qt.rect(r.x, r.y, r.width, r.height);
        ed.future = [];
        ed.dirty = true;
    }

    function undo() {
        if (!ed.history.length)
            return;
        const h = ed.history[ed.history.length - 1];
        ed.history = ed.history.slice(0, -1);
        if (h.type === "add") {
            ed.future = ed.future.concat([{ type: "add", mark: ed.marks[ed.marks.length - 1] }]);
            ed.marks = ed.marks.slice(0, -1);
        } else {
            ed.future = ed.future.concat([{ type: "crop", prev: ed.plain(ed.crop) }]);
            ed.crop = Qt.rect(h.prev.x, h.prev.y, h.prev.width, h.prev.height);
        }
        ed.dirty = true;
    }

    function redo() {
        if (!ed.future.length)
            return;
        const f = ed.future[ed.future.length - 1];
        ed.future = ed.future.slice(0, -1);
        if (f.type === "add") {
            ed.marks = ed.marks.concat([f.mark]);
            ed.history = ed.history.concat([{ type: "add" }]);
        } else {
            ed.history = ed.history.concat([{ type: "crop", prev: ed.plain(ed.crop) }]);
            ed.crop = Qt.rect(f.prev.x, f.prev.y, f.prev.width, f.prev.height);
        }
        ed.dirty = true;
    }

    function nextStep() {
        return ed.marks.filter(m => m.kind === "number").length + 1;
    }

    function commitText() {
        if (!ed.typing)
            return;
        const t = typer.text.trim();
        if (t)
            ed.add({ kind: "text", color: String(ed.ink), size: ed.textSize(), x1: ed.typing.x, y1: ed.typing.y, x2: ed.typing.x, y2: ed.typing.y, text: typer.text });
        ed.typing = null;
        typer.text = "";
        ed.forceActiveFocus();
    }

    // ── drawing ─────────────────────────────────────────────────────────
    function clampX(x) {
        return Math.max(0, Math.min(ed.imgW, x));
    }
    function clampY(y) {
        return Math.max(0, Math.min(ed.imgH, y));
    }

    // Shift: lines snap to 45°, boxes and circles become squares and circles
    function constrain(d, shift) {
        if (!shift)
            return d;
        const dx = d.x2 - d.x1, dy = d.y2 - d.y1;
        if (d.kind === "line" || d.kind === "arrow") {
            const a = Math.round(Math.atan2(dy, dx) / (Math.PI / 4)) * Math.PI / 4;
            const len = Math.hypot(dx, dy);
            return Object.assign({}, d, { x2: d.x1 + Math.cos(a) * len, y2: d.y1 + Math.sin(a) * len });
        }
        if (d.kind === "rect" || d.kind === "ellipse" || d.kind === "blur" || d.kind === "pixelate") {
            const s = Math.max(Math.abs(dx), Math.abs(dy));
            return Object.assign({}, d, { x2: d.x1 + Math.sign(dx || 1) * s, y2: d.y1 + Math.sign(dy || 1) * s });
        }
        return d;
    }

    function press(x, y) {
        ed.leaving = false;
        x = ed.clampX(x);
        y = ed.clampY(y);
        if (ed.tool === "crop") {
            ed.cropDraft = { x1: x, y1: y, x2: x, y2: y };
        } else if (ed.tool === "text") {
            ed.commitText();
            ed.typing = { x: x, y: y - ed.textSize() * 0.6 };
            Qt.callLater(() => typer.forceActiveFocus());
        } else if (ed.tool === "number") {
            ed.add({ kind: "number", color: String(ed.ink), size: ed.stepSize(), x1: x, y1: y, x2: x, y2: y, n: ed.nextStep() });
        } else {
            ed.draft = { kind: ed.tool, color: String(ed.ink), size: ed.stroke(), x1: x, y1: y, x2: x, y2: y, points: [Qt.point(x, y)] };
        }
    }

    function move(x, y, shift) {
        x = ed.clampX(x);
        y = ed.clampY(y);
        if (ed.cropDraft) {
            ed.cropDraft = Object.assign({}, ed.cropDraft, { x2: x, y2: y });
        } else if (ed.draft) {
            const d = Object.assign({}, ed.draft, { x2: x, y2: y });
            if (d.kind === "pen" || d.kind === "marker") {
                const last = d.points[d.points.length - 1];
                if (Math.hypot(x - last.x, y - last.y) >= 1.5 / ed.fit)
                    d.points = d.points.concat([Qt.point(x, y)]);
            }
            ed.draft = ed.constrain(d, shift);
        }
    }

    function release() {
        if (ed.cropDraft) {
            const c = ed.cropDraft;
            ed.cropDraft = null;
            const r = Qt.rect(Math.min(c.x1, c.x2), Math.min(c.y1, c.y2), Math.abs(c.x2 - c.x1), Math.abs(c.y2 - c.y1));
            if (r.width >= 8 && r.height >= 8)
                ed.setCrop(r);
        } else if (ed.draft) {
            const d = ed.draft;
            ed.draft = null;
            const big = Math.hypot(d.x2 - d.x1, d.y2 - d.y1) >= 4 || (d.points && d.points.length > 2);
            if (big)
                ed.add(d);
        }
    }

    // ── out ─────────────────────────────────────────────────────────────
    // The edited picture, at its own full size, written to `path`.
    function render(path, then) {
        ed.commitText();
        if (ed.tool === "crop")
            ed.tool = "arrow";
        const size = Qt.size(Math.round(ed.view.width), Math.round(ed.view.height));
        Qt.callLater(() => frame.grabToImage(result => then(result.saveToFile(path)), size));
    }

    function copy(close) {
        const path = Acorn.copyPath();
        ed.render(path, ok => {
            if (!ok)
                return ed.say("Couldn't copy it");
            Quickshell.execDetached(["sh", "-c", 'wl-copy --type image/png < "$1"', "sh", path]);
            ed.dirty = false;
            if (close)
                Acorn.close();
            else
                ed.say("Copied");
        });
    }

    function save() {
        const path = Acorn.savePath();
        ed.render(path, ok => {
            if (!ok)
                return ed.say("Couldn't save to " + Acorn.pretty(path));
            ed.dirty = false;
            ed.say("Saved to " + Acorn.pretty(path));
        });
    }

    function showFolder() {
        Quickshell.execDetached(["sh", "-c",
            'dbus-send --session --print-reply --dest=org.freedesktop.FileManager1 /org/freedesktop/FileManager1 '
            + 'org.freedesktop.FileManager1.ShowItems array:string:"file://$1" string:"" >/dev/null 2>&1 || xdg-open "$(dirname "$1")"',
            "sh", Acorn.file]);
    }

    function leave() {
        if (ed.typing) {
            ed.typing = null;
            typer.text = "";
            ed.forceActiveFocus();
        } else if (ed.draft || ed.cropDraft) {
            ed.draft = null;
            ed.cropDraft = null;
        } else if (ed.dirty && !ed.leaving) {
            ed.leaving = true;
            ed.say("Not copied or saved yet · Esc again to close");
        } else {
            Acorn.close();
        }
    }

    function say(text) {
        ed.toast = text;
        toastTimer.restart();
    }

    Timer {
        id: retry
        interval: 350
        onTriggered: ed.load()
    }

    // what the file looks like, when it won't open
    Process {
        id: probe
        command: ["sh", "-c", 'ls -l -- "$1" 2>&1; command -v file >/dev/null && file -b -- "$1" 2>&1', "sh", Acorn.file]
        stdout: StdioCollector {
            onStreamFinished: ed.why = this.text.trim()
        }
    }

    Timer {
        id: toastTimer
        interval: 2600
        onTriggered: {
            ed.toast = "";
            ed.leaving = false;
        }
    }

    Connections {
        target: Acorn
        function onOpenedChanged() {
            ed.reset();
        }
    }

    Component.onCompleted: ed.reset()

    Keys.onPressed: event => {
        const ctrl = event.modifiers & Qt.ControlModifier;
        const shift = event.modifiers & Qt.ShiftModifier;
        if (ctrl && event.key === Qt.Key_Z) {
            if (shift)
                ed.redo();
            else
                ed.undo();
        } else if (ctrl && event.key === Qt.Key_Y) {
            ed.redo();
        } else if (ctrl && event.key === Qt.Key_C) {
            ed.copy(false);
        } else if (ctrl && event.key === Qt.Key_S) {
            ed.save();
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            ed.copy(true);
        } else if (event.key === Qt.Key_Escape) {
            ed.leave();
        } else if (!ctrl && event.key >= Qt.Key_1 && event.key <= Qt.Key_3) {
            ed.weight = event.key - Qt.Key_1;
        } else if (!ctrl) {
            const t = ed.tools.find(t => t.key === event.text.toUpperCase());
            if (!t)
                return;
            ed.pick(t.id);
        } else {
            return;
        }
        event.accepted = true;
    }

    // ── the top bar: the file, and what to do with it ───────────────────
    Rectangle {
        id: toolbar
        width: parent.width
        height: Theme.rem(3.2)
        color: Theme.colors.frame

        StyledText {
            x: Theme.space.lg
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - actions.width - Theme.space.lg * 3
            elide: Text.ElideMiddle
            text: "Acorn · " + Acorn.file.split("/").pop()
            color: Theme.colors.subtext
            font.pixelSize: Theme.font.sm
        }

        Row {
            id: actions
            anchors.right: parent.right
            anchors.rightMargin: Theme.space.md
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.rem(0.2)

            AcornButton {
                glyph: "󰕌"
                label: "Undo (Ctrl+Z)"
                onHinted: text => ed.hint = text
                enabled: ed.history.length > 0
                onClicked: ed.undo()
            }
            AcornButton {
                glyph: "󰑎"
                label: "Redo (Ctrl+Shift+Z)"
                onHinted: text => ed.hint = text
                enabled: ed.future.length > 0
                onClicked: ed.redo()
            }
            AcornButton {
                glyph: "󰆟"
                label: "Uncrop"
                onHinted: text => ed.hint = text
                visible: ed.crop.width > 0
                onClicked: ed.setCrop(Qt.rect(0, 0, 0, 0))
            }

            AcornSep {}

            AcornButton {
                glyph: "󰆏"
                label: "Copy (Ctrl+C) · Enter copies and closes"
                onHinted: text => ed.hint = text
                onClicked: ed.copy(false)
            }
            AcornButton {
                glyph: "󰆓"
                label: "Save to " + Acorn.pretty(Acorn.saveDir) + " (Ctrl+S)"
                onHinted: text => ed.hint = text
                onClicked: ed.save()
            }
            AcornButton {
                glyph: "󰝰"
                label: "Show in folder"
                onHinted: text => ed.hint = text
                onClicked: ed.showFolder()
            }
            AcornButton {
                glyph: "󰅖"
                label: "Close (Esc)"
                onHinted: text => ed.hint = text
                onClicked: ed.leave()
            }
        }

        Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width
            height: 1
            color: Theme.colors.border
        }
    }

    // ── the side bar: tools, colours, thickness ─────────────────────────
    Rectangle {
        id: sidebar
        anchors.top: toolbar.bottom
        anchors.bottom: status.top
        width: Theme.rem(3.6)
        color: Theme.colors.frame

        Flickable {
            anchors.fill: parent
            anchors.topMargin: Theme.space.sm
            contentHeight: side.implicitHeight + Theme.space.md
            boundsBehavior: Flickable.StopAtBounds
            clip: true

            Column {
                id: side
                width: parent.width
                spacing: Theme.rem(0.2)

                Repeater {
                    model: ed.tools
                    delegate: AcornButton {
                        required property var modelData
                        x: (side.width - width) / 2
                        glyph: modelData.glyph
                        label: `${modelData.label} (${modelData.key})`
                        onHinted: text => ed.hint = text
                        checked: ed.tool === modelData.id
                        onClicked: ed.pick(modelData.id)
                    }
                }

                AcornSep {
                    across: true
                }

                Grid {
                    x: (side.width - width) / 2
                    columns: 2
                    spacing: Theme.rem(0.3)

                    Repeater {
                        model: ed.inks
                        delegate: Rectangle {
                            id: swatch
                            required property var modelData
                            width: Theme.rem(1.25)
                            height: width
                            radius: width / 2
                            color: modelData
                            border.width: Qt.colorEqual(ed.ink, modelData) ? 3 : 1
                            border.color: Qt.colorEqual(ed.ink, modelData) ? Theme.colors.text : Theme.colors.border

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    ed.ink = swatch.modelData;
                                    ed.forceActiveFocus();
                                }
                            }
                        }
                    }
                }

                AcornSep {
                    across: true
                }

                Repeater {
                    model: 3
                    delegate: AcornButton {
                        id: thick
                        required property int index
                        x: (side.width - width) / 2
                        label: ["Thin (1)", "Medium (2)", "Thick (3)"][index]
                        onHinted: text => ed.hint = text
                        checked: ed.weight === index
                        onClicked: ed.weight = index
                        Rectangle {
                            anchors.centerIn: parent
                            width: Theme.rem(0.9)
                            height: [2, 4, 7][thick.index]
                            radius: height / 2
                            color: thick.checked ? Theme.colors.accent : Theme.colors.subtext
                        }
                    }
                }
            }
        }

        Rectangle {
            anchors.right: parent.right
            width: 1
            height: parent.height
            color: Theme.colors.border
        }
    }

    // ── the picture ─────────────────────────────────────────────────────
    Item {
        id: stage
        anchors.top: toolbar.bottom
        anchors.bottom: status.top
        anchors.left: sidebar.right
        anchors.right: parent.right
        clip: true

        // a quiet checkerboard-free backdrop
        Rectangle {
            anchors.fill: parent
            color: Theme.colors.base
        }

        // what gets saved: exactly the part in view, nothing around it
        Item {
            id: frame
            anchors.centerIn: parent
            width: ed.view.width * ed.fit
            height: ed.view.height * ed.fit
            clip: true

            // the picture at its own size, scaled to fit; marks live in its pixels
            Item {
                id: sheet
                x: -ed.view.x * ed.fit
                y: -ed.view.y * ed.fit
                width: ed.imgW
                height: ed.imgH
                scale: ed.fit
                transformOrigin: Item.TopLeft

                Image {
                    id: shot
                    source: ed.shotUrl
                    cache: false
                    smooth: true
                    mipmap: true
                    asynchronous: true
                    onStatusChanged: {
                        if (status === Image.Error)
                            ed.failed();
                    }
                }

                Repeater {
                    model: ed.marks
                    delegate: Mark {
                        required property var modelData
                        note: modelData
                        picture: shot
                    }
                }

                Loader {
                    active: ed.draft !== null
                    sourceComponent: Mark {
                        note: ed.draft
                        picture: shot
                    }
                }

                // writing: the text where it will go
                TextInput {
                    id: typer
                    visible: ed.typing !== null
                    x: ed.typing ? ed.typing.x : 0
                    y: ed.typing ? ed.typing.y : 0
                    color: ed.ink
                    font.pixelSize: ed.textSize()
                    font.weight: Font.Bold
                    cursorVisible: visible
                    onAccepted: ed.commitText()
                    Keys.onEscapePressed: ed.leave()
                }

                MouseArea {
                    anchors.fill: parent
                    z: -1
                    enabled: ed.loaded
                    cursorShape: ed.tool === "text" ? Qt.IBeamCursor : Qt.CrossCursor
                    onPressed: mouse => ed.press(mouse.x, mouse.y)
                    onPositionChanged: mouse => {
                        if (pressed)
                            ed.move(mouse.x, mouse.y, mouse.modifiers & Qt.ShiftModifier);
                    }
                    onReleased: ed.release()
                }
            }
        }

        // cropping: everything outside the kept part dims
        Item {
            visible: ed.tool === "crop"
            x: frame.x
            y: frame.y
            width: frame.width
            height: frame.height

            readonly property var r: ed.cropDraft
                ? Qt.rect(Math.min(ed.cropDraft.x1, ed.cropDraft.x2), Math.min(ed.cropDraft.y1, ed.cropDraft.y2),
                    Math.abs(ed.cropDraft.x2 - ed.cropDraft.x1), Math.abs(ed.cropDraft.y2 - ed.cropDraft.y1))
                : ed.crop.width > 0 ? ed.crop : Qt.rect(0, 0, ed.imgW, ed.imgH)
            readonly property real rx: r.x * ed.fit
            readonly property real ry: r.y * ed.fit
            readonly property real rw: r.width * ed.fit
            readonly property real rh: r.height * ed.fit

            Rectangle { x: 0; y: 0; width: parent.width; height: parent.ry; color: "#99000000" }
            Rectangle { x: 0; y: parent.ry + parent.rh; width: parent.width; height: parent.height - y; color: "#99000000" }
            Rectangle { x: 0; y: parent.ry; width: parent.rx; height: parent.rh; color: "#99000000" }
            Rectangle { x: parent.rx + parent.rw; y: parent.ry; width: parent.width - x; height: parent.rh; color: "#99000000" }
            Rectangle {
                x: parent.rx
                y: parent.ry
                width: parent.rw
                height: parent.rh
                color: "transparent"
                border.width: 2
                border.color: Theme.colors.accent
            }
        }

        StyledText {
            anchors.centerIn: parent
            visible: shot.status === Image.Error
            width: parent.width * 0.8
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            text: "Couldn't open " + Acorn.pretty(Acorn.file) + (ed.why ? "\n\n" + ed.why : "")
            color: Theme.colors.subtext
        }

        // a short message: Copied, Saved to …
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Theme.space.lg
            visible: ed.toast !== ""
            width: toastText.implicitWidth + Theme.space.lg * 2
            height: toastText.implicitHeight + Theme.space.sm * 2
            radius: height / 2
            color: Theme.colors.overlay
            border.width: 1
            border.color: Theme.colors.border

            StyledText {
                id: toastText
                anchors.centerIn: parent
                text: ed.toast
                font.pixelSize: Theme.font.sm
            }
        }
    }

    // ── the status line ─────────────────────────────────────────────────
    Rectangle {
        id: status
        anchors.bottom: parent.bottom
        width: parent.width
        height: Theme.rem(2)
        color: Theme.colors.frame

        StyledText {
            x: Theme.space.md
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.colors.subtext
            font.pixelSize: Theme.font.xs
            text: ed.hint || (ed.tool === "crop" ? "Drag to keep a part · pick another tool when done"
                : ed.tool === "text" ? "Click where the text goes · Enter to place it"
                : "Shift: straight lines, squares and circles · Enter copies and closes")
        }
        StyledText {
            anchors.right: parent.right
            anchors.rightMargin: Theme.space.md
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.colors.faint
            font.pixelSize: Theme.font.xs
            text: ed.loaded ? `${Math.round(ed.view.width)} × ${Math.round(ed.view.height)} · ${Math.round(ed.fit * 100)}%` : ""
        }
    }
}
