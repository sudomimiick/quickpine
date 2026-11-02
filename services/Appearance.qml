pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.common

// How the shell looks right now, beyond Theme's fixed tokens: dark or light,
// and "glass" (whether the bar, panels, power menu, pop-up and launcher are
// see-through).
//
// Dark or light follows Config.appearance.style (Grove → Appearance): "dark",
// "light", or "auto" (light from lightFrom until lightUntil). It reaches your
// apps too (scripts/theme.sh: GTK, Qt via qt6ct, the colour-scheme setting
// browsers follow) and Hyprland's window borders, as Config.appearance says.
//   qs ipc call appearance toggleTheme | setTheme dark | light | auto
//   hl.bind("SUPER + SHIFT + T", hl.dsp.global("quickshell:theme"))
//
// Glass follows Config.wallpaper.glassMode (Grove → Glass): "auto" = on with the
// moving wallpapers (Canopy, Brook), off with Still; or always "on" / "off".
// Flip it yourself any time: the "Glass" chip in the display panel,
//   qs ipc call appearance toggleGlass | setGlass on | off | auto
// or a key bound to quickshell:glass. What you choose holds until you next
// switch the wallpaper between Still, Canopy and Brook.
Singleton {
    id: root

    // ── dark or light ───────────────────────────────────────────────────────
    function minutes(hhmm) {
        const m = String(hhmm).match(/^(\d{1,2}):(\d{2})$/);
        return m ? Number(m[1]) * 60 + Number(m[2]) : -1;
    }

    function daytime(d, from, until) {
        const now = d.getHours() * 60 + d.getMinutes();
        const a = root.minutes(from);
        const b = root.minutes(until);
        if (a < 0 || b < 0)
            return true;
        return a <= b ? now >= a && now < b : now >= a || now < b;
    }

    readonly property string style: Config.appearance.style
    readonly property bool light: root.style === "light"
        || (root.style === "auto" && root.daytime(Time.date, Config.appearance.lightFrom, Config.appearance.lightUntil))

    // GTK_THEME set in your Hyprland config wins over everything: GTK apps stay that way
    readonly property string gtkThemeEnv: String(Quickshell.env("GTK_THEME") ?? "")

    function setTheme(v) {
        if (["dark", "light", "auto"].indexOf(v) >= 0)
            Settings.set("appearance.style", v);
    }

    function toggleTheme() {
        root.setTheme(root.light ? "dark" : "light");
    }

    Binding {
        target: Theme
        property: "light"
        value: root.light
    }

    property bool bordersWere: false

    // the rest of the desktop: apps and Hyprland's borders
    function applyTheme() {
        const light = root.light;
        const borders = Config.appearance.borders;
        const c = light ? ["rgba(6c5cb5ee)", "rgba(3c6cb0ee)", "rgba(c4c4ccaa)"] : ["rgba(b4a7e0ee)", "rgba(92acd6ee)", "rgba(3a3a44aa)"];
        // borders just switched off: let Hyprland read your config's own again
        const b = borders ? "1" : root.bordersWere ? "reset" : "0";
        root.bordersWere = borders;
        Quickshell.execDetached(["sh", Quickshell.shellPath("scripts/theme.sh"), light ? "light" : "dark",
            Config.appearance.apps ? "1" : "0", b, Hyprland.usingLua ? "lua" : "conf"].concat(c));
    }

    onLightChanged: themeSoon.restart()

    Connections {
        target: Config.appearance
        function onAppsChanged() {
            themeSoon.restart();
        }
        function onBordersChanged() {
            themeSoon.restart();
        }
    }

    // a moment after login, and after Hyprland reloads its config (borders)
    Timer {
        id: themeSoon
        running: true
        interval: 1500
        onTriggered: root.applyTheme()
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "configreloaded" && Config.appearance.borders)
                themeSoon.restart();
        }
    }

    GlobalShortcut {
        name: "theme"
        description: "Dark or light"
        onPressed: root.toggleTheme()
    }

    // "" = follow glassMode · "on" · "off"
    property string glassChoice: ""
    readonly property bool usual: Config.wallpaper.glassMode === "on" || (Config.wallpaper.glassMode !== "off" && Wallpaper.live)
    readonly property bool glass: glassChoice === "on" || (glassChoice === "" && root.usual)

    function setGlass(v) {
        const want = v === "on" || v === true ? "on" : v === "off" || v === false ? "off" : "";
        // a choice that matches the usual anyway is no choice: keep following it
        const follows = want === "" || (want === "on") === root.usual;
        root.glassChoice = follows ? "" : want;
        store.setText(JSON.stringify({ glass: root.glassChoice }) + "\n");
    }

    function toggleGlass() {
        root.setGlass(root.glass ? "off" : "on");
    }

    Binding {
        target: Theme
        property: "glass"
        value: root.glass
    }

    // switching the wallpaper mode hands glass back to it
    Connections {
        target: Wallpaper
        function onModeChanged() {
            if (Wallpaper.loaded && root.glassChoice !== "")
                root.setGlass("");
        }
    }

    // …and so does choosing a different glass mode in Grove
    Connections {
        target: Config.wallpaper
        function onGlassModeChanged() {
            if (root.glassChoice !== "")
                root.setGlass("");
        }
    }

    FileView {
        id: store
        path: Quickshell.statePath("appearance.json")
        blockLoading: true
        printErrors: false
    }

    Component.onCompleted: {
        try {
            const saved = JSON.parse(store.text());
            if (saved?.glass === "on" || saved?.glass === "off")
                root.glassChoice = saved.glass;
        } catch (e) {}
    }

    GlobalShortcut {
        name: "glass"
        description: "See-through bar and panels on or off"
        onPressed: root.toggleGlass()
    }

    IpcHandler {
        target: "appearance"

        function toggleGlass(): void {
            root.toggleGlass();
        }
        function setGlass(value: string): void {
            root.setGlass(value === "auto" ? "" : value);
        }
        function toggleTheme(): void {
            root.toggleTheme();
        }
        function setTheme(value: string): void {
            root.setTheme(value);
        }
        function getTheme(): string {
            return root.style + (root.style === "auto" ? (root.light ? " (light now)" : " (dark now)") : "");
        }
        function getGlass(): string {
            return root.glassChoice === "" ? (root.glass ? "auto (on)" : "auto (off)") : root.glassChoice;
        }
    }
}
