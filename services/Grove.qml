pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.common

// Grove, QuickPine's settings app (modules/grove), in the style of GNOME's
// Settings: pages on the left, each a few short lists. A change applies at
// once (Settings.qml keeps it in ~/.config/quickpine/settings.json), and
// Ctrl+Z, or Undo on the note at the bottom, takes it back.
//
// Hyprland's own settings (windows, animations, shortcuts, monitors, input…)
// are HyprMod's job: Grove's Hyprland page opens it.
//
// It's in the launcher (Sprout) as "Grove": the shell writes its desktop entry
// to ~/.local/share/applications/quickpine-grove.desktop when it starts.
//
//   qs ipc call grove open | close | toggle
//   qs ipc call grove openPage bar        wallpaper · appearance · bar · notifications ·
//                                         launcher · screenshots · sound · power · hyprland · about
//   hl.bind("SUPER + I", hl.dsp.global("quickshell:grove"))
Singleton {
    id: root

    property bool shown: false
    property string page: "wallpaper"

    // what Undo puts back: [{ key, before, label }] or [{ all: {…}, label }], newest last
    property var history: []
    property string note: ""          // the note at the bottom ("Clock changed")
    property int noted: 0             // bumps with every note (restarts its timer)

    function open(p) {
        if (p)
            root.page = String(p);
        root.shown = true;
    }

    function close() {
        root.shown = false;
    }

    function value(key) {
        return Settings.get(key);
    }

    function changed(key) {
        return Settings.has(key);
    }

    // change one setting, at once, and remember how to take it back
    function set(key, v, label) {
        if (JSON.stringify(v) === JSON.stringify(Settings.get(key)))
            return;
        root.history = root.history.concat([{ key: key, before: Settings.has(key) ? Settings.shell[key] : null, label: label ?? "" }]).slice(-100);
        Settings.set(key, v);
        root.say((label || "Setting") + " changed");
    }

    function reset(key, label) {
        if (!Settings.has(key))
            return;
        root.history = root.history.concat([{ key: key, before: Settings.shell[key], label: label ?? "" }]).slice(-100);
        Settings.set(key, null);
        root.say((label || "Setting") + " back to its default");
    }

    function resetAll() {
        if (!Object.keys(Settings.shell).length)
            return;
        root.history = root.history.concat([{ all: Object.assign({}, Settings.shell), label: "Every setting" }]).slice(-100);
        for (const k of Object.keys(Settings.shell))
            Settings.set(k, null);
        root.say("Every setting back to its default");
    }

    function undo() {
        if (!root.history.length)
            return;
        const h = root.history[root.history.length - 1];
        root.history = root.history.slice(0, -1);
        if (h.all) {
            for (const k of Object.keys(h.all))
                Settings.set(k, h.all[k]);
        } else {
            Settings.set(h.key, h.before);
        }
        root.say("Undone: " + (h.label || "the last change"));
    }

    function say(text) {
        root.note = text;
        root.noted += 1;
    }

    // ── HyprMod, for Hyprland's own settings ────────────────────────────────
    property bool hyprmod: false

    function openHyprMod() {
        Quickshell.execDetached(["hyprmod"]);
    }

    Process {
        id: findHyprMod
        command: ["sh", "-c", "command -v hyprmod"]
        onExited: code => root.hyprmod = code === 0
    }

    onShownChanged: {
        if (root.shown)
            findHyprMod.running = true;
    }

    // ── in the launcher ─────────────────────────────────────────────────────
    readonly property string appsDir: String(Quickshell.env("XDG_DATA_HOME") || (Quickshell.env("HOME") + "/.local/share")) + "/applications"
    readonly property string entry: [
        "[Desktop Entry]",
        "Type=Application",
        "Name=Grove",
        "GenericName=QuickPine Settings",
        "Comment=Wallpaper, glass, bar, notifications, launcher, screenshots and more",
        `Icon=${Quickshell.shellPath("assets/grove.svg")}`,
        "Exec=qs ipc call grove open",
        "Terminal=false",
        "Categories=Settings;DesktopSettings;",
        "Keywords=settings;preferences;quickpine;pinecone;wallpaper;canopy;brook;glass;bar;clock;notifications;launcher;screenshot;",
        "StartupNotify=false",
        ""
    ].join("\n")

    Component.onCompleted: Quickshell.execDetached(["sh", "-c",
        'rm -f "$1/pinecone-grove.desktop"; f="$1/quickpine-grove.desktop"; [ "$(cat "$f" 2>/dev/null)" = "$2" ] && exit 0; mkdir -p "$1" && printf "%s\\n" "$2" > "$f"',
        "sh", root.appsDir, root.entry.replace(/\n$/, "")])

    GlobalShortcut {
        name: "grove"
        description: "Open Grove, the settings app"
        onPressed: root.shown ? root.close() : root.open("")
    }

    IpcHandler {
        target: "grove"

        function open(): void {
            root.open("");
        }
        function openPage(page: string): void {
            root.open(page);
        }
        function close(): void {
            root.close();
        }
        function toggle(): void {
            root.shown ? root.close() : root.open("");
        }
    }
}
