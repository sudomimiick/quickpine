pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// What you changed in Grove, QuickPine's settings app, kept in
// ~/.config/quickpine/settings.json:
//
//   { "shell": { "bar.timeFormat": "HH:mm", "wallpaper.glass": 0.6, … } }
//
// Config.qml reads every knob Grove offers through pick(), so a change shows
// up at once, and the file can be edited by hand too (it's watched). A key
// that isn't there means Config.qml's own value.
Singleton {
    id: root

    readonly property string dir: String(Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/quickpine"
    readonly property string path: root.dir + "/settings.json"

    property var shell: ({})          // key → your value
    property var rest: ({})           // anything else in the file, kept as it is
    // key → Config.qml's value, filled in as Config asks (never reassigned, so
    // reading it doesn't make bindings depend on anything)
    readonly property var defaults: ({})

    // Config.qml: your value for `key` if there is one (of the same kind), else `fallback`
    function pick(key, fallback) {
        root.defaults[key] = fallback;
        return root.fit(root.shell[key], fallback);
    }

    function has(key) {
        return root.shell[key] !== undefined && root.shell[key] !== null;
    }

    // as it is now: yours, else the default
    function get(key) {
        return root.fit(root.shell[key], root.defaults[key]);
    }

    // a value of the same kind as the default, or the default
    function fit(v, fallback) {
        if (v === undefined || v === null)
            return fallback;
        if (typeof fallback === "number")
            return typeof v === "number" && isFinite(v) ? v : fallback;
        if (typeof fallback === "boolean")
            return typeof v === "boolean" ? v : fallback;
        if (typeof fallback === "string")
            return typeof v === "string" ? v : fallback;
        if (Array.isArray(fallback))
            return Array.isArray(v) ? v : fallback;
        return v;
    }

    // change one; null (or the default itself) = back to the default
    function set(key, value) {
        const out = Object.assign({}, root.shell);
        if (value === null || value === undefined || JSON.stringify(value) === JSON.stringify(root.defaults[key]))
            delete out[key];
        else
            out[key] = value;
        root.shell = out;
        store.setText(JSON.stringify(Object.assign({}, root.rest, { shell: root.shell }), null, 2) + "\n");
    }

    function read() {
        let d = {};
        try {
            d = JSON.parse(store.text()) ?? {};
        } catch (e) {
            if (store.text().trim())
                console.warn("Pinecone: " + root.path + " isn't valid JSON; using the defaults until it is");
            d = {};
        }
        const obj = v => v && typeof v === "object" && !Array.isArray(v) ? v : {};
        root.shell = obj(d.shell);
        const rest = Object.assign({}, obj(d));
        delete rest.shell;
        root.rest = rest;
    }

    FileView {
        id: store
        path: root.path
        blockLoading: true       // read before the first frame: no flash of the defaults
        watchChanges: true
        printErrors: false
        onLoaded: root.read()
        onFileChanged: store.reload()
    }
}
