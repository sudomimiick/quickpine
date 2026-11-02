pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.common

// Your wallpapers: the folders, the one in use, and small thumbnails for the
// picker. The shell draws the wallpaper itself (modules/wallpaper), which is what
// lets it open the screen down the middle onto the new one.
//
// Three kinds, each with its own folder (the picker switches between them):
//   Still   pictures                            ~/Pictures/Wallpapers/Still
//   Canopy  pictures that move in depth with    ~/Pictures/Wallpapers/Canopy
//           the cursor (your own; see Depth)
//   Brook   video loops (mp4, webm, mkv, mov)   ~/Pictures/Wallpapers/Brook
//
//   hl.bind("SUPER + SHIFT + W", hl.dsp.global("quickshell:wallpaper"))
//   qs ipc call wallpaper next | previous | random | set ~/Pictures/Wallpapers/Still/x.jpg | rescan
//   qs ipc call wallpaper setMode still | canopy | brook · toggleMode (round the three)
Singleton {
    id: root

    readonly property var modes: ["still", "canopy", "brook"]
    readonly property string home: String(Quickshell.env("HOME") ?? "")
    readonly property string directory: root.expand(Config.wallpaper.directory).replace(/\/+$/, "")
    readonly property string canopyDirectory: root.expand(Config.wallpaper.canopyDirectory).replace(/\/+$/, "")
    readonly property string brookDirectory: root.expand(Config.wallpaper.brookDirectory).replace(/\/+$/, "")
    // the folder the three sit in (older versions kept Still's pictures loose in it)
    readonly property string parentDir: root.directory.replace(/\/[^/]*$/, "")
    readonly property bool stillLayout: /\/Still$/.test(root.directory)
    // the folder the picker shows: each kind has its own
    readonly property string listDir: root.dirFor(root.mode)

    // Worked out from `mode` itself, never from canopy/brook: those are bindings
    // too, and while the kind changes one of them can still hold the old answer
    // (Brook → Canopy read the Canopy folder for videos and found none)
    function dirFor(m) {
        return m === "canopy" ? root.canopyDirectory : m === "brook" ? root.brookDirectory : root.directory;
    }
    readonly property string thumbDir: Quickshell.cachePath("wallpapers")

    property var files: []            // every one in this kind's folder, sorted
    property var listed: ({})         // folder → its files when last looked through (switching kinds shows these at once)
    property var thumbs: ({})         // file → its thumbnail
    property var missing: ({})        // file → true while its thumbnail is being made
    property var posters: ({})        // video → a still of its first frame, screen-sized ("" if none could be made)
    property string current: ""       // the one on screen
    property var lastByMode: ({})     // kind → the wallpaper you had in it, for switching back
    property string preview: ""       // the one the picker rests on: decoded ahead so Enter is instant
    property string mode: "still"     // still · canopy · brook, remembered with the wallpaper
    readonly property bool canopy: mode === "canopy" && Config.wallpaper.draw
    readonly property bool brook: mode === "brook" && Config.wallpaper.draw
    readonly property bool live: root.canopy || root.brook   // a moving kind (the bar goes see-through)
    property bool brookBroken: false  // the video player couldn't load (qt6-multimedia missing)
    property bool scanning: false
    property bool loaded: false       // the remembered wallpaper has been read

    property var pendingFiles: []
    property var pendingThumbs: ({})
    property string scanDir: ""       // the folder the running scan is looking through
    property string scanKind: ""      // …and for which kind
    property bool rescan: false       // the folder changed while a scan was running
    property bool dropping: false     // a stale scan is being stopped: ignore what it still says
    property var thumbQueue: []       // [kind, [files]] waiting for the thumbnail maker
    property bool modeSwitched: false // pick this kind's wallpaper once its folder is read
    property string waiting: ""       // a video to set once its poster is ready

    function expand(p) {
        return String(p ?? "").replace(/^~(?=\/|$)/, root.home);
    }

    // a file:// URL that survives spaces, # and % in names
    function url(path) {
        if (!path)
            return "";
        return "file://" + path.split("/").map(s => encodeURIComponent(s)).join("/");
    }

    function isVideo(path) {
        return /\.(mp4|webm|mkv|mov|m4v)$/i.test(String(path ?? ""));
    }

    // what to draw for a wallpaper as a still picture (transitions, the base
    // under a video): the picture itself, or a video's poster
    function picture(path) {
        if (!path)
            return "";
        return root.isVideo(path) ? (root.posters[path] ?? "") : path;
    }

    // "~/Pictures/Wallpapers/mountains-at-dawn.jpg" → "mountains at dawn"
    function title(path) {
        const file = String(path ?? "").split("/").pop() ?? "";
        return file.replace(/\.[^.]+$/, "").replace(/[-_]+/g, " ").trim();
    }

    function thumbUrl(path) {
        return root.url(root.thumbs[path] ?? "");
    }

    function indexOf(path) {
        return root.files.indexOf(path);
    }

    function set(path) {
        const p = root.expand(path);
        if (!p || p === root.current)
            return;
        // a video waits for its poster, so the change can split onto it
        if (root.isVideo(p) && !(p in root.posters)) {
            root.waiting = p;
            root.makePoster(p);
            return;
        }
        root.current = p;
        root.lastByMode = Object.assign({}, root.lastByMode, { [root.mode]: p });
        root.save();
        const cmd = Config.wallpaper.onChange;
        if (cmd && cmd.length)
            Quickshell.execDetached(cmd.map(a => String(a).replace(/%f/g, root.picture(p) || p)));
    }

    // ── video posters ───────────────────────────────────────────────────────
    function posterPath(video) {
        return root.thumbDir + "/poster-" + Qt.md5(video) + ".jpg";
    }

    function makePoster(video) {
        if (posterJob.running)
            return; // the one running finishes first, then root.waiting is looked at
        posterJob.video = video;
        posterJob.command = ["sh", "-c",
            'mkdir -p "$(dirname "$2")"; [ -s "$2" ] && exit 0; '
            + 'command -v ffmpeg >/dev/null || exit 3; '
            + 'ffmpeg -nostdin -loglevel error -y -ss 0.4 -i "$1" -frames:v 1 -vf "scale=\'min($3,iw)\':-2" "$2"; '
            + '[ -s "$2" ] || ffmpeg -nostdin -loglevel error -y -i "$1" -frames:v 1 -vf "scale=\'min($3,iw)\':-2" "$2"; '
            + '[ -s "$2" ] && exit 5', // 5: made just now
            "sh", video, root.posterPath(video), String(root.posterWidth)];
        posterJob.running = true;
    }

    function posterMade(video, ok, made) {
        const p = ok ? root.posterPath(video) : "";
        if (made && root.posters[video] === p) {
            // it was already being shown (taken on trust after a restart) before it
            // existed: drop it for a moment so the picture loads again
            const without = Object.assign({}, root.posters);
            delete without[video];
            root.posters = without;
            Qt.callLater(() => root.posterMade(video, ok, false));
            return;
        }
        root.posters = Object.assign({}, root.posters, { [video]: p });
        const next = root.waiting;
        if (next && !(next in root.posters))
            return root.makePoster(next);
        if (next) {
            root.waiting = "";
            if (next !== root.current)
                root.set(next);
        }
    }

    // as wide as the widest screen, in real pixels
    readonly property int posterWidth: {
        let m = 1280;
        const screens = Quickshell.screens;
        for (let i = 0; i < screens.length; i++)
            m = Math.max(m, Math.round(screens[i].width * (screens[i].devicePixelRatio || 1)));
        return m;
    }

    Process {
        id: posterJob
        property string video: ""
        onExited: code => root.posterMade(posterJob.video, code === 0 || code === 5, code === 5)
    }

    // ── kinds ───────────────────────────────────────────────────────────────
    function setMode(m) {
        m = { normal: "still", interactive: "canopy" }[m] ?? m;
        if (root.modes.indexOf(m) < 0 || m === root.mode)
            return;
        if (root.current)
            root.lastByMode = Object.assign({}, root.lastByMode, { [root.mode]: root.current });
        root.mode = m;
        root.save();
        // the picker shows this kind's folder as it was last time, straight away,
        // and the wallpaper goes back to the one you had in it at once; the
        // folder is then read again (a deleted one, or none yet: its first)
        root.files = root.listed[root.dirFor(m)] ?? [];
        const want = root.lastByMode[m];
        if (want && Config.wallpaper.draw)
            root.set(want);
        root.modeSwitched = true;
        root.scan();
    }

    function toggleMode() {
        root.setMode(root.modes[(root.modes.indexOf(root.mode) + 1) % root.modes.length]);
    }

    function save() {
        store.setText(JSON.stringify({ path: root.current, mode: root.mode, byMode: root.lastByMode, layout: 2 }) + "\n");
    }

    function step(d) {
        const n = root.files.length;
        if (!n)
            return;
        const i = root.indexOf(root.current);
        root.set(root.files[((i < 0 ? 0 : i + d) % n + n) % n]);
    }

    function random() {
        const n = root.files.length;
        if (n < 2)
            return root.step(1);
        let i = root.indexOf(root.current);
        let j = i;
        while (j === i)
            j = Math.floor(Math.random() * n);
        root.set(root.files[j]);
    }

    function scan() {
        if (lister.running) {
            // another folder now: stop that look at once rather than wait for it
            if (root.scanDir !== root.dirFor(root.mode) || root.scanKind !== root.mode) {
                root.rescan = true;
                root.dropping = true;
                lister.running = false;
            }
            return;
        }
        root.dropping = false;
        root.scanning = true;
        root.pendingFiles = [];
        root.scanKind = root.mode;
        root.scanDir = root.dirFor(root.mode);
        // Still leaves the Canopy and Brook folders out (if you point it at a folder holding them)
        const still = root.mode === "still";
        lister.command = ["sh", Quickshell.shellPath("scripts/wallpapers.sh"), root.scanDir, root.thumbDir,
            String(Config.wallpaper.thumbnailSize), still ? root.canopyDirectory : "", still ? root.brookDirectory : "",
            root.mode === "brook" ? "videos" : "pictures", "list"];
        lister.running = true;
    }

    // after switching kind: back to the wallpaper you had in it, if it's still there
    function pickForMode() {
        root.modeSwitched = false;
        if (!root.files.length || !Config.wallpaper.draw)
            return;
        const want = root.lastByMode[root.mode];
        if (want && root.files.indexOf(want) >= 0)
            root.set(want);
        else if (root.files.indexOf(root.current) < 0)
            root.set(root.files[0]);
    }

    // one line from scripts/wallpapers.sh
    function take(line) {
        if (root.dropping)
            return;
        const f = line.split("\t");
        if (f[0] === "F" && f[1]) {
            root.pendingFiles.push(f[1]);
        } else if (f[0] === "E") {
            if (root.scanDir !== root.dirFor(root.mode) || root.scanKind !== root.mode)
                return; // the kind changed meanwhile; a fresh scan follows
            root.files = root.pendingFiles;
            root.listed = Object.assign({}, root.listed, { [root.scanDir]: root.files });
            root.pendingFiles = [];
            root.pendingMissing = [];
            if (root.modeSwitched)
                root.pickForMode();
            // nothing chosen yet (a fresh install): start with the first one
            if (!root.current && root.loaded && root.files.length && Config.wallpaper.draw)
                root.set(root.files[0]);
        } else if (f[0] === "T" && f[1] && f[2]) {
            root.pendingThumbs[f[1]] = f[2];
            thumbBatch.restart();
        } else if (f[0] === "M" && f[1]) {
            root.pendingMissing.push(f[1]);
        }
    }

    property var pendingMissing: []

    Process {
        id: lister
        stdout: SplitParser {
            onRead: line => root.take(line)
        }
        onExited: {
            root.scanning = false;
            thumbBatch.stop();
            root.flushThumbs();
            if (!root.dropping && root.pendingMissing.length)
                root.queueThumbs(root.scanKind === "brook" ? "videos" : "pictures", root.pendingMissing);
            root.pendingMissing = [];
            root.dropping = false;
            if (root.rescan || root.scanDir !== root.dirFor(root.mode) || root.scanKind !== root.mode) {
                root.rescan = false;
                root.scan();
            }
        }
    }

    // Missing thumbnails are made by a second process, one folder's worth at a
    // time, so a slow video never holds up the list (or a switch of kinds).
    function queueThumbs(kind, list) {
        const todo = list.filter(f => !(f in root.missing));
        if (!todo.length)
            return;
        const m = Object.assign({}, root.missing);
        for (const f of todo)
            m[f] = true;
        root.missing = m;
        root.thumbQueue = root.thumbQueue.concat([[kind, todo]]);
        root.nextThumbs();
    }

    function nextThumbs() {
        if (thumber.running || !root.thumbQueue.length)
            return;
        const job = root.thumbQueue[0];
        root.thumbQueue = root.thumbQueue.slice(1);
        thumber.files = job[1];
        thumber.command = ["sh", Quickshell.shellPath("scripts/wallpapers.sh"), "--make", root.thumbDir,
            String(Config.wallpaper.thumbnailSize), job[0]].concat(job[1]);
        thumber.running = true;
    }

    Process {
        id: thumber
        property var files: []
        stdout: SplitParser {
            onRead: line => {
                const f = line.split("\t");
                if (f[0] === "T" && f[1] && f[2]) {
                    root.pendingThumbs[f[1]] = f[2];
                    thumbBatch.restart();
                }
            }
        }
        onExited: {
            thumbBatch.stop();
            root.flushThumbs();
            // done with these, made or not (a broken file stays without one)
            const m = Object.assign({}, root.missing);
            for (const f of thumber.files)
                delete m[f];
            root.missing = m;
            root.nextThumbs();
        }
    }

    // thumbnails arrive in bursts; hand them over a few times a second, not per line
    function flushThumbs() {
        if (Object.keys(root.pendingThumbs).length === 0)
            return;
        root.thumbs = Object.assign({}, root.thumbs, root.pendingThumbs);
        root.pendingThumbs = {};
    }

    Timer {
        id: thumbBatch
        interval: 60
        onTriggered: root.flushThumbs()
    }

    // the wallpaper you had last time — read straight away (it's tiny), so the
    // wallpaper starts decoding the moment the shell starts
    FileView {
        id: store
        path: Quickshell.statePath("wallpaper.json")
        blockLoading: true
        printErrors: false
        onLoaded: root.readSaved()
        onLoadFailed: root.readSaved()
    }

    // older versions said "normal" and "interactive", kept the moving pictures
    // in Wallpapers/Interactive, and Still's pictures loose in Wallpapers
    function migrate(name) {
        return { normal: "still", interactive: "canopy" }[name] ?? name;
    }

    function migratePath(p, old) {
        p = String(p ?? "");
        const interactive = root.parentDir + "/Interactive/";
        if (p.startsWith(interactive))
            return root.canopyDirectory + "/" + p.slice(interactive.length);
        // a picture that sat loose in Wallpapers now lives in Wallpapers/Still
        if (old && root.stillLayout && p.startsWith(root.parentDir + "/") && p.slice(root.parentDir.length + 1).indexOf("/") < 0)
            return root.directory + "/" + p.slice(root.parentDir.length + 1);
        return p;
    }

    property var saved: null

    function readSaved() {
        if (root.loaded || mover.running)
            return;
        try {
            root.saved = JSON.parse(store.text());
        } catch (e) {
            root.saved = null;
        }
        // once, after updating: move the loose pictures into Still first, then
        // read the remembered ones at their new place
        if (root.stillLayout && root.saved?.layout !== 2) {
            mover.running = true;
            return;
        }
        root.useSaved(false);
    }

    function useSaved(old) {
        const saved = root.saved;
        if (saved?.path && !root.current)
            root.current = root.migratePath(saved.path, old);
        const m = root.migrate(saved?.mode);
        if (root.modes.indexOf(m) >= 0)
            root.mode = m;
        if (saved?.byMode && typeof saved.byMode === "object") {
            const by = {};
            for (const k in saved.byMode)
                by[root.migrate(k)] = root.migratePath(saved.byMode[k], old);
            root.lastByMode = by;
        }
        root.loaded = true;
        if (old)
            root.save();
        if (root.isVideo(root.current)) {
            // after a restart its poster is almost always there already: show it
            // straight away, and only make it if it turns out to be missing
            root.posters = Object.assign({}, root.posters, { [root.current]: root.posterPath(root.current) });
            root.makePoster(root.current);
        }
    }

    // Wallpapers/Interactive → Wallpapers/Canopy, loose pictures in Wallpapers →
    // Wallpapers/Still (never overwriting; folders inside Wallpapers stay put)
    Process {
        id: mover
        command: ["sh", "-c",
            'p=$1; [ -d "$p/Interactive" ] && [ ! -e "$3" ] && mv -- "$p/Interactive" "$3"; mkdir -p -- "$2" "$3" "$4"; '
            + 'find "$p" -maxdepth 1 -type f \\( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.webp" '
            + '-o -iname "*.bmp" -o -iname "*.jxl" -o -iname "*.avif" \\) -exec mv -n -t "$2" -- {} + 2>/dev/null; exit 0',
            "sh", root.parentDir, root.directory, root.canopyDirectory, root.brookDirectory]
        onExited: root.useSaved(true)
        onRunningChanged: {
            // couldn't start (no sh?): carry on without moving anything
            if (!running && !root.loaded)
                Qt.callLater(() => {
                    if (!root.loaded && !mover.running)
                        root.useSaved(true);
                });
        }
    }

    Component.onCompleted: {
        root.readSaved();
        Quickshell.execDetached(["mkdir", "-p", "--", root.directory, root.canopyDirectory, root.brookDirectory]);
    }

    // look through the folder (and make missing thumbnails) a moment after login,
    // and again whenever the picker opens
    Timer {
        running: true
        interval: 1500
        onTriggered: root.scan()
    }

    Connections {
        target: Drawers
        function onCurrentChanged() {
            if (Drawers.current === "wallpaper")
                root.scan();
            else
                root.preview = "";
        }
    }

    // a folder changed in Grove: look through the new one, once everything
    // depending on it has caught up
    onListDirChanged: {
        if (root.loaded)
            Qt.callLater(root.scan);
    }

    GlobalShortcut {
        name: "wallpaper"
        description: "Open or close the wallpaper picker"
        onPressed: Drawers.toggle("wallpaper", "", -1)
    }

    IpcHandler {
        target: "wallpaper"

        function set(path: string): void {
            root.set(path);
        }
        function next(): void {
            root.step(1);
        }
        function previous(): void {
            root.step(-1);
        }
        function random(): void {
            root.random();
        }
        function rescan(): void {
            root.scan();
        }
        function get(): string {
            return root.current;
        }
        function setMode(mode: string): void {
            root.setMode(mode);
        }
        function toggleMode(): void {
            root.toggleMode();
        }
        function getMode(): string {
            return root.mode;
        }
    }
}
