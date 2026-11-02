pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.common

// What Canopy (the depth wallpaper) needs, shared by every screen
// (modules/wallpaper/DepthLayer.qml draws it):
//
//  · the current wallpaper's depth layers, made by scripts/depth.py the first
//    time (a few seconds; the plain picture shows meanwhile) and cached after;
//  · the shader, built once by scripts/build-shaders.sh if it isn't yet;
//  · where the cursor is. The wallpaper sits under every window, so it never
//    sees the mouse itself; Hyprland is asked over its socket, about 30 times a
//    second while the cursor moves, a few times a second while it rests, and
//    not at all when no screen is showing the effect;
//  · which screens may move: only those whose workspace has no windows, or only
//    windows of Config.wallpaper.depth.apps (a terminal, say), and nothing
//    fullscreen.
//
//   qs ipc call depth prepare     try again (after installing what was missing)
//   qs ipc call depth status
Singleton {
    id: root

    // ── the layers ──────────────────────────────────────────────────────────
    readonly property bool wanted: Wallpaper.canopy && Wallpaper.current !== "" && !Wallpaper.isVideo(Wallpaper.current)
    property string path: ""          // the picture the layers below belong to
    property string folder: ""        // its cache folder (layers.png, fill.jpg)
    property bool layered: false      // has a subject and a fill (else a plain depth warp)
    property real range: 0.25         // the most anything moves, in camera-swing units (from depth.py)
    property real nearest: 0          // the backdrop's lowest motion, -1 … 1 (where the shader's search starts)
    property string status: ""        // "" · "preparing" · "failed" · "missing"
    property string message: ""       // why it failed, or what to install
    property string progress: ""      // "downloading the depth model · 40%" while preparing
    readonly property bool ready: wanted && shaderReady && folder !== "" && path === Wallpaper.current

    property string jobPath: ""
    property string queued: ""
    property bool jobDone: false
    property bool checking: false     // re-checking layers already in use (after a restart): no "preparing" unless there's work

    // results are sized for the biggest screen, in real pixels
    readonly property int maxPx: {
        let m = 1280;
        const screens = Quickshell.screens;
        for (let i = 0; i < screens.length; i++)
            m = Math.max(m, Math.round(Math.max(screens[i].width, screens[i].height) * (screens[i].devicePixelRatio || 1)));
        return m;
    }

    function url(file) {
        return root.folder ? Wallpaper.url(root.folder + "/" + file) : "";
    }

    function prepare(force, check) {
        if (!root.wanted)
            return;
        if (!build.running && (force || !root.shaderTried))
            root.buildShader();
        const p = Wallpaper.current;
        if (!force && !check && p === root.path && root.status !== "preparing")
            return; // ready, or failed already: don't keep retrying
        if (job.running) {
            root.queued = p;
            return;
        }
        root.queued = "";
        root.jobPath = p;
        root.jobDone = false;
        root.checking = !!check && p === root.path && root.folder !== "";
        if (!root.checking) {
            root.status = "preparing";
            root.message = "";
            root.progress = "";
        }
        job.command = ["python3", Quickshell.shellPath("scripts/depth.py"), "--max", String(root.maxPx)]
            .concat(Config.wallpaper.depth.separator ? [] : ["--no-separator"]).concat([p]);
        job.running = true;
    }

    // one line from depth.py
    function take(line) {
        const f = line.split("\t");
        if (f[1] !== root.jobPath)
            return;
        if (f[0] === "P") {
            if (root.checking) {
                // the cached layers are gone after all: it's real work, say so
                root.checking = false;
                root.folder = "";
                root.status = "preparing";
            }
            root.progress = f[2] === "download" ? `downloading the depth model · ${f[3] ?? 0}%`
                : f[2] === "download-separator" ? `downloading the subject model · ${f[3] ?? 0}%`
                : f[2] === "depth" ? "reading depth" : f[2] === "subject" ? "finding the near part" : "painting behind it";
        } else if (f[0] === "D" && f[2]) {
            root.jobDone = true;
            root.path = root.jobPath;
            root.folder = f[2];
            root.layered = f[3] === "layered";
            root.range = Math.max(0.01, Number(f[4]) || 0.25);
            root.nearest = Math.max(-1, Math.min(1, Number(f[5]) || 0));
            root.status = "";
            root.progress = "";
            root.checking = false;
            root.remember();
        } else if (f[0] === "X") {
            root.jobDone = true;
            root.path = root.jobPath;
            root.folder = "";
            root.status = "failed";
            root.message = f[2] ?? "";
            root.progress = "";
        }
    }

    // the layers in use, kept for the next start: Canopy can move the moment the
    // shell is up, before depth.py has even started (it checks them afterwards)
    function remember() {
        store.setText(JSON.stringify({ path: root.path, folder: root.folder, layered: root.layered, range: root.range,
            nearest: root.nearest, shader: root.shaderReady }) + "\n");
    }

    FileView {
        id: store
        path: Quickshell.statePath("depth.json")
        blockLoading: true
        printErrors: false
    }

    function restore() {
        let d;
        try {
            d = JSON.parse(store.text());
        } catch (e) {
            return;
        }
        if (d?.shader === true)
            root.shaderReady = true; // built last time; build-shaders.sh still checks it's current
        if (!d?.path || !d.folder || d.path !== Wallpaper.current)
            return;
        root.path = d.path;
        root.folder = d.folder;
        root.layered = d.layered === true;
        root.range = Math.max(0.01, Number(d.range) || 0.25);
        root.nearest = Math.max(-1, Math.min(1, Number(d.nearest) || 0));
    }

    function jobEnded(code) {
        root.checking = false;
        if (!root.jobDone) {
            root.path = root.jobPath;
            root.folder = "";
            root.status = code === 2 ? "missing" : "failed";
            root.message = code === undefined ? "python3 couldn't start (sudo pacman -S python)" : root.message || `depth.py stopped (${code})`;
            root.progress = "";
        } else if (code === 2) {
            root.status = "missing";
        }
        root.jobDone = true;
        if (root.queued && root.queued !== root.path)
            Qt.callLater(root.prepare);
    }

    Process {
        id: job
        stdout: SplitParser {
            onRead: line => root.take(line)
        }
        onExited: code => root.jobEnded(code)
        // a process that can't start never says it exited
        onRunningChanged: {
            if (!running)
                Qt.callLater(() => {
                    if (!root.jobDone && !job.running)
                        root.jobEnded(undefined);
                });
        }
    }

    // ── the shader ──────────────────────────────────────────────────────────
    property bool shaderReady: false
    property bool shaderTried: false
    property int shaderRev: 0          // bumped when it's rebuilt while in use, so Qt loads it again
    readonly property string shaderUrl: shaderReady
        ? Wallpaper.url(Quickshell.shellPath("modules/wallpaper/shaders/depth.frag.qsb")) + (shaderRev ? "?v=" + shaderRev : "") : ""

    function buildShader() {
        root.shaderTried = true;
        build.running = true;
    }

    Process {
        id: build
        command: ["sh", Quickshell.shellPath("scripts/build-shaders.sh"), "--if-needed"]
        stdout: StdioCollector {
            id: buildOut
        }
        stderr: StdioCollector {
            id: buildErr
        }
        onExited: code => {
            if (code === 0 && root.shaderReady && buildOut.text.indexOf("built") >= 0)
                root.shaderRev += 1;
            const was = root.shaderReady;
            root.shaderReady = code === 0;
            if (was !== root.shaderReady && root.folder)
                root.remember();
            if (code !== 0) {
                root.status = code === 2 ? "missing" : "failed";
                root.message = buildErr.text.trim() || "couldn't build the shader";
            }
        }
    }

    // already on Canopy when the shell starts (after a login, say): last time's
    // layers at once, then depth.py checks them
    Component.onCompleted: {
        root.restore();
        Qt.callLater(() => root.prepare(false, true));
    }

    // switching to Canopy again also retries what failed (after installing it, say)
    onWantedChanged: {
        if (root.wanted)
            root.prepare(root.status === "failed" || root.status === "missing");
    }

    Connections {
        target: Wallpaper
        function onCurrentChanged() {
            root.prepare();
        }
    }

    // ── which screens may move ──────────────────────────────────────────────
    function calm(monitor) {
        const ws = monitor?.activeWorkspace;
        if (!ws || ws.hasFullscreen)
            return false;
        const apps = (Config.wallpaper.depth.apps ?? []).map(a => String(a).toLowerCase());
        for (const t of ws.toplevels.values) {
            const app = String(t.wayland?.appId ?? t.lastIpcObject?.class ?? "").toLowerCase();
            if (!app || apps.indexOf(app) < 0)
                return false;
        }
        return true;
    }

    readonly property bool anyCalm: Hyprland.monitors.values.some(m => root.calm(m))

    // ── the cursor ──────────────────────────────────────────────────────────
    property real cursorX: 0
    property real cursorY: 0
    property bool still: false        // hasn't moved for a moment: ask less often
    property bool resting: false      // hasn't moved for Config.wallpaper.depth.idleAfter
    property string reply: ""
    property double asked: 0

    // Hyprland answers `j/cursorpos` with {"x": …, "y": …} and hangs up
    function takeCursor(text) {
        let pos;
        try {
            pos = JSON.parse(text);
        } catch (e) {
            return;
        }
        if (typeof pos?.x !== "number" || typeof pos?.y !== "number")
            return;
        if (pos.x === root.cursorX && pos.y === root.cursorY)
            return;
        root.cursorX = pos.x;
        root.cursorY = pos.y;
        root.still = false;
        root.resting = false;
        stillTimer.restart();
        restTimer.restart();
    }

    Socket {
        id: sock
        path: Hyprland.requestSocketPath
        // Hyprland's answer has no newline at the end, so take it raw and read
        // it once the connection closes
        parser: SplitParser {
            splitMarker: ""
            onRead: data => root.reply += data
        }
        onConnectionStateChanged: {
            if (sock.connected) {
                root.reply = "";
                root.asked = Date.now();
                sock.write("j/cursorpos");
                sock.flush();
            } else if (root.reply) {
                root.takeCursor(root.reply);
                root.reply = "";
            }
        }
    }

    Timer {
        id: poll
        running: root.ready && root.anyCalm
        repeat: true
        interval: root.still ? 250 : Math.max(16, Config.wallpaper.depth.pollMs)
        onTriggered: {
            if (!sock.connected)
                sock.connected = true;
            else if (Date.now() - root.asked > 1000)
                sock.connected = false; // no answer: hang up and ask again next time
        }
    }

    Timer {
        id: stillTimer
        interval: 1500
        onTriggered: root.still = true
    }

    Timer {
        id: restTimer
        interval: Math.max(500, Config.wallpaper.depth.idleAfter)
        onTriggered: root.resting = true
    }

    IpcHandler {
        target: "depth"

        function prepare(): void {
            root.prepare(true);
        }
        function status(): string {
            if (!root.wanted)
                return "off (the wallpaper isn't on Canopy)";
            if (root.status)
                return `${root.status}: ${root.progress || root.message}`;
            return root.ready ? `ready (${root.layered ? "layered" : "flat"}): ${root.folder}` : "waiting";
        }
    }
}
