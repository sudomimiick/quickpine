pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Which app opens what: web links, folders, text, Markdown, PDFs, pictures,
// videos, music, archives (Grove → Default Apps). Kept by gio in
// ~/.config/mimeapps.list, the file xdg-open, browsers, file managers and the
// launcher all go by — so a change applies everywhere at once.
//   scripts/default-apps.sh holds each kind's file types.
Singleton {
    id: root

    // kind → { current: "mpv.desktop", apps: ["mpv.desktop", "vlc.desktop"] }
    property var kinds: ({})
    property bool missing: false      // no gio (glib2)
    property bool loaded: false
    property bool loading: false
    property var pending: ({})

    readonly property string script: Quickshell.shellPath("scripts/default-apps.sh")

    function refresh() {
        if (lister.running) {
            again.restart();
            return;
        }
        root.loading = true;
        root.pending = {};
        lister.running = true;
    }

    function take(line) {
        const f = line.split("\t");
        if (f[0] === "X") {
            root.missing = true;
            root.loaded = true;
        } else if (f[0] === "K" && f[1]) {
            root.pending[f[1]] = { current: f[2] ?? "", apps: [] };
        } else if (f[0] === "A" && f[2] && root.pending[f[1]]) {
            root.pending[f[1]].apps.push(f[2]);
        } else if (f[0] === "E") {
            root.missing = false;
            root.kinds = root.pending;
            root.pending = {};
            root.loaded = true;
        }
    }

    function entry(app) {
        const id = String(app ?? "").replace(/\.desktop$/, "");
        return id ? DesktopEntries.byId(id) : null;
    }

    // "mpv.desktop" → "mpv Media Player"
    function name(app) {
        if (!app)
            return "None";
        const e = root.entry(app);
        return e?.name || String(app).replace(/\.desktop$/, "");
    }

    function byName(a, b) {
        return a[1].localeCompare(b[1]);
    }

    // [[app, name], …] that open this kind, then "Other app…"
    function options(kind) {
        const k = root.kinds[kind];
        const list = (k?.apps ?? []).map(a => [a, root.name(a)]).sort(root.byName);
        if (k?.current && !list.some(o => o[0] === k.current))
            list.unshift([k.current, root.name(k.current)]);
        list.push(["?other", "Other app…"]);
        return list;
    }

    // every app in the launcher, for "Other app…"
    function others() {
        const seen = {};
        const list = [];
        for (const e of DesktopEntries.applications.values) {
            if (e.noDisplay || !e.id || seen[e.id])
                continue;
            seen[e.id] = true;
            list.push([e.id + ".desktop", e.name || e.id]);
        }
        return list.sort(root.byName);
    }

    // all: every one of the kind's types (an app picked from "Other app…"),
    // not only the ones it says it opens
    function set(kind, app, all) {
        if (!kind || !app)
            return;
        const k = Object.assign({}, root.kinds);
        k[kind] = Object.assign({ apps: [] }, k[kind] ?? {}, { current: app });
        root.kinds = k;
        Quickshell.execDetached(["sh", root.script, "set", kind, app, all ? "all" : "some"]);
        again.restart();
    }

    Process {
        id: lister
        command: ["sh", root.script, "list"]
        stdout: SplitParser {
            onRead: line => root.take(line)
        }
        onExited: root.loading = false
    }

    // read it back once the change is written (and after a busy refresh)
    Timer {
        id: again
        interval: 1500
        onTriggered: root.refresh()
    }

    // fresh each time the page opens (apps get installed in between)
    Connections {
        target: Grove
        function onPageChanged() {
            if (Grove.shown && Grove.page === "apps")
                root.refresh();
        }
        function onShownChanged() {
            if (Grove.shown && Grove.page === "apps")
                root.refresh();
        }
    }
}
