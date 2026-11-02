import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.common
import qs.services
import qs.widgets

// One row of a page, made from its description in Pages.qml: a PrefRow with
// the right control on the right. Changes go straight to Grove.set (applied
// at once, undoable).
Item {
    id: pref

    required property var spec
    property bool first: false
    property Item menu: null              // the window's popover (Menu.qml)
    property Item picker: null            // the window's folder and file chooser (Picker.qml)

    readonly property string key: pref.spec.key ?? ""
    readonly property string type: pref.spec.type ?? ""
    readonly property var value: pref.key ? Grove.value(pref.key) : undefined
    readonly property bool needsMet: {
        const n = pref.spec.needs;
        if (!n)
            return true;
        if (typeof n === "string")
            return Grove.value(n) === true;
        const v = String(Grove.value(n[0]));
        const want = String(n[1]);
        return want.startsWith("!") ? v !== want.slice(1) : v === want;
    }

    implicitHeight: loader.item ? loader.item.implicitHeight : 0

    function set(v) {
        Grove.set(pref.key, v, pref.spec.title);
    }

    // "75%", "4.5 s", "Subtle ●───── Strong" is drawn by the slider itself
    function shown(v) {
        const s = pref.spec;
        return (Number(v) * (s.scale ?? 1)).toFixed(s.decimals ?? 0) + (s.unit ?? "");
    }

    function home(p) {
        const h = String(Quickshell.env("HOME") ?? "");
        return String(p ?? "").replace(/^~(?=\/|$)/, h);
    }

    Loader {
        id: loader
        width: parent.width
        sourceComponent: ({
                switch: switchC,
                combo: comboC,
                segmented: segmentedC,
                gtkWarning: Appearance.gtkThemeEnv ? warningC : null,
                nightMissing: NightLight.missing ? missingC : null,
                appsMissing: DefaultApps.missing ? missingC : null,
                defaultApp: appC,
                lockNow: lockNowC,
                slider: sliderC,
                spin: spinC,
                entry: entryC,
                folder: entryC,
                kind: kindC,
                depth: depthC,
                hyprmod: hyprmodC,
                blurRule: blurC,
                shortcut: shortcutC,
                files: filesC,
                resetAll: resetC
            })[pref.type] ?? null
    }

    Component {
        id: switchC
        PrefRow {
            id: sw
            readonly property bool checked: pref.spec.on !== undefined ? pref.value === pref.spec.on : pref.value === true
            title: pref.spec.title
            subtitle: pref.spec.subtitle ?? ""
            first: pref.first
            dim: !pref.needsMet
            activatable: true
            changed: Grove.changed(pref.key)
            onActivated: pref.set(pref.spec.on !== undefined ? (checked ? pref.spec.off : pref.spec.on) : !checked)
            onResetRequested: Grove.reset(pref.key, pref.spec.title)

            Toggle {
                anchors.verticalCenter: parent.verticalCenter
                offColor: Adw.track
                checked: sw.checked
                onToggled: sw.activated()
            }
        }
    }

    Component {
        id: comboC
        PrefRow {
            id: combo
            readonly property var chosen: (pref.spec.options ?? []).find(o => String(o[0]) === String(pref.value))
            title: pref.spec.title
            subtitle: pref.spec.subtitle ?? ""
            first: pref.first
            dim: !pref.needsMet
            activatable: true
            changed: Grove.changed(pref.key)
            onActivated: pref.menu?.show(arrow, pref.spec.options, pref.value, v => pref.set(v))
            onResetRequested: Grove.reset(pref.key, pref.spec.title)

            GText {
                anchors.verticalCenter: parent.verticalCenter
                text: combo.chosen ? combo.chosen[1] : String(pref.value ?? "")
                color: Adw.dim
            }
            Glyph {
                id: arrow
                anchors.verticalCenter: parent.verticalCenter
                text: "󰍝"
                color: Adw.dim
            }
        }
    }

    // which app opens a kind of file (DefaultApps); "Other app…" lists them all
    Component {
        id: appC
        PrefRow {
            id: appRow
            readonly property string current: DefaultApps.kinds[pref.spec.kind]?.current ?? ""
            readonly property var app: DefaultApps.entry(appRow.current)

            function pick(options, all) {
                pref.menu?.show(appArrow, options, appRow.current, v => {
                    if (v === "?other")
                        appRow.pick(DefaultApps.others(), true);
                    else
                        DefaultApps.set(pref.spec.kind, v, all);
                });
            }

            title: pref.spec.title
            subtitle: pref.spec.subtitle ?? ""
            first: pref.first
            dim: DefaultApps.missing
            activatable: DefaultApps.loaded && !DefaultApps.missing
            onActivated: appRow.pick(DefaultApps.options(pref.spec.kind), false)

            IconImage {
                anchors.verticalCenter: parent.verticalCenter
                visible: !!appRow.app?.icon
                implicitSize: Theme.rem(1.4)
                source: appRow.app?.icon ? Quickshell.iconPath(appRow.app.icon, true) : ""
                asynchronous: true
            }
            GText {
                anchors.verticalCenter: parent.verticalCenter
                text: !DefaultApps.loaded ? "…" : DefaultApps.name(appRow.current)
                color: Adw.dim
            }
            Glyph {
                id: appArrow
                anchors.verticalCenter: parent.verticalCenter
                text: "󰍝"
                color: Adw.dim
            }
        }
    }

    Component {
        id: segmentedC
        PrefRow {
            title: pref.spec.title
            subtitle: pref.spec.subtitle ?? ""
            first: pref.first
            dim: !pref.needsMet
            changed: Grove.changed(pref.key)
            onResetRequested: Grove.reset(pref.key, pref.spec.title)

            Segmented {
                anchors.verticalCenter: parent.verticalCenter
                options: pref.spec.options ?? []
                current: pref.value
                onPicked: v => pref.set(v)
            }
        }
    }

    Component {
        id: warningC
        PrefRow {
            title: "󰀪  " + pref.spec.title
            subtitle: pref.spec.subtitle + " (it's set to " + Appearance.gtkThemeEnv + ")"
            first: pref.first
        }
    }

    Component {
        id: missingC
        PrefRow {
            title: "\u26a0  " + pref.spec.title
            subtitle: pref.spec.subtitle
            first: pref.first
        }
    }

    Component {
        id: lockNowC
        PrefRow {
            title: pref.spec.title
            subtitle: pref.spec.subtitle ?? ""
            first: pref.first

            GroveButton {
                anchors.verticalCenter: parent.verticalCenter
                glyph: "󰍁"
                label: "Lock"
                onClicked: {
                    Grove.close();
                    Lock.lock();
                }
            }
        }
    }

    Component {
        id: sliderC
        PrefRow {
            title: pref.spec.title
            subtitle: pref.spec.subtitle ?? ""
            first: pref.first
            dim: !pref.needsMet
            changed: Grove.changed(pref.key)
            onResetRequested: Grove.reset(pref.key, pref.spec.title)

            GText {
                anchors.verticalCenter: parent.verticalCenter
                visible: !!pref.spec.ends
                text: pref.spec.ends?.[0] ?? ""
                color: Adw.dim
                font.pixelSize: Adw.caption
            }
            Slider {
                readonly property real lo: pref.spec.min ?? 0
                anchors.verticalCenter: parent.verticalCenter
                trackColor: Adw.track
                width: Theme.rem(13)
                to: (pref.spec.max ?? 1) - lo
                stepSize: pref.spec.step ?? 0
                value: Math.max(0, Math.min(to, Number(pref.value ?? lo) - lo))
                // applied when let go (each change is one step to undo)
                property real pending: NaN
                onMoved: v => pending = lo + v
                onCommitted: {
                    if (isNaN(pending))
                        return;
                    const step = pref.spec.step ?? 0;
                    const v = step > 0 ? Math.round(pending / step) * step : pending;
                    pending = NaN;
                    pref.set(Number(v.toFixed(6)));
                }
            }
            GText {
                anchors.verticalCenter: parent.verticalCenter
                text: pref.spec.ends ? pref.spec.ends[1] : pref.shown(pref.value)
                color: Adw.dim
                font.pixelSize: Adw.caption
                width: pref.spec.ends ? implicitWidth : Theme.rem(3.5)
                horizontalAlignment: Text.AlignRight
            }
        }
    }

    Component {
        id: spinC
        PrefRow {
            title: pref.spec.title
            subtitle: pref.spec.subtitle ?? ""
            first: pref.first
            dim: !pref.needsMet
            changed: Grove.changed(pref.key)
            onResetRequested: Grove.reset(pref.key, pref.spec.title)

            GroveButton {
                anchors.verticalCenter: parent.verticalCenter
                circular: true
                glyph: "󰍴"
                enabled: Number(pref.value) > (pref.spec.min ?? 0)
                onClicked: pref.set(Math.max(pref.spec.min ?? 0, Number(pref.value) - (pref.spec.step ?? 1)))
            }
            GText {
                anchors.verticalCenter: parent.verticalCenter
                width: Theme.rem(2.6)
                horizontalAlignment: Text.AlignHCenter
                text: String(pref.value) + (pref.spec.unit ?? "")
            }
            GroveButton {
                anchors.verticalCenter: parent.verticalCenter
                circular: true
                glyph: "󰐕"
                enabled: Number(pref.value) < (pref.spec.max ?? 100)
                onClicked: pref.set(Math.min(pref.spec.max ?? 100, Number(pref.value) + (pref.spec.step ?? 1)))
            }
        }
    }

    // text (Adwaita's entry row): the title above what you type; applied on
    // Enter or when you leave it. Folders get an Open button.
    Component {
        id: entryC
        PrefRow {
            id: entry
            readonly property string text: Array.isArray(pref.value) ? pref.value.join(pref.spec.words ? " " : ", ") : String(pref.value ?? "")
            title: pref.spec.title
            subtitle: pref.spec.subtitle ?? ""
            first: pref.first
            dim: !pref.needsMet
            changed: Grove.changed(pref.key)
            onResetRequested: Grove.reset(pref.key, pref.spec.title)

            Field {
                anchors.verticalCenter: parent.verticalCenter
                width: Theme.rem(15)
                text: entry.text
                onEdited: t => {
                    t = t.trim();
                    if (t === entry.text)
                        return;
                    if (pref.spec.list)
                        pref.set(t.split(pref.spec.words ? /\s+/ : ",").map(s => s.trim()).filter(s => s));
                    else if (t || pref.spec.allowEmpty)
                        pref.set(t);
                }
            }
            GroveButton {
                anchors.verticalCenter: parent.verticalCenter
                visible: pref.type === "folder"
                flat: true
                circular: true
                glyph: "󰥩"
                onClicked: pref.picker?.choose(entry.text, pref.spec.file
                    ? { file: true, title: "Choose a picture", filters: ["*.png", "*.jpg", "*.jpeg", "*.webp", "*.gif", "*.svg", "*.PNG", "*.JPG", "*.JPEG", "*.GIF"] }
                    : { title: "Choose a folder" }, p => pref.set(p))
            }
        }
    }

    Component {
        id: kindC
        PrefRow {
            title: pref.spec.title
            subtitle: ({ still: "Pictures", canopy: "Your pictures, moving in depth with the cursor", brook: "Video loops" })[Wallpaper.mode] ?? ""
            first: pref.first

            Segmented {
                anchors.verticalCenter: parent.verticalCenter
                options: [["still", "Still"], ["canopy", "Canopy"], ["brook", "Brook"]]
                current: Wallpaper.mode
                onPicked: v => Wallpaper.setMode(v)
            }
        }
    }

    Component {
        id: depthC
        PrefRow {
            title: !Wallpaper.canopy ? "Not in use" : Depth.status === "preparing" ? "Preparing…"
                : Depth.status ? "Couldn't add depth" : Depth.ready ? "Moving" : "Waiting"
            subtitle: !Wallpaper.canopy ? "The wallpaper is on " + (Wallpaper.mode === "brook" ? "Brook" : "Still") + "."
                : Depth.status === "preparing" ? (Depth.progress || "The first time takes a few seconds")
                : Depth.status ? (Depth.message || "")
                : Depth.ready ? (Depth.layered ? "Subject and background apart" : "In one layer (no clear subject)") : ""
            first: pref.first
        }
    }

    Component {
        id: hyprmodC
        PrefRow {
            title: pref.spec.title
            subtitle: Grove.hyprmod ? pref.spec.subtitle : "HyprMod isn't installed. It's in the AUR: yay -S hyprmod"
            first: pref.first
            activatable: Grove.hyprmod
            onActivated: Grove.openHyprMod()

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                visible: Grove.hyprmod
                text: "󰏌"
                color: Adw.dim
            }
            GroveButton {
                anchors.verticalCenter: parent.verticalCenter
                visible: !Grove.hyprmod
                glyph: "󰆏"
                label: "Copy"
                onClicked: {
                    Quickshell.execDetached(["wl-copy", "yay -S hyprmod"]);
                    Grove.say("Copied: yay -S hyprmod");
                }
            }
        }
    }

    Component {
        id: blurC
        PrefRow {
            id: blur
            readonly property string rule: 'hl.layer_rule({ match = { namespace = "^qs-(frame|osd|launcher)$" }, blur = true, ignore_alpha = 0.3 })'
            title: pref.spec.title
            subtitle: pref.spec.subtitle
            first: pref.first

            GroveButton {
                anchors.verticalCenter: parent.verticalCenter
                glyph: "󰆏"
                label: "Copy rule"
                onClicked: {
                    Quickshell.execDetached(["wl-copy", blur.rule]);
                    Grove.say("Copied the blur rule");
                }
            }
        }
    }

    Component {
        id: shortcutC
        PrefRow {
            title: pref.spec.title
            subtitle: "quickshell:" + pref.spec.name
            first: pref.first

            GroveButton {
                anchors.verticalCenter: parent.verticalCenter
                flat: true
                circular: true
                glyph: "󰆏"
                onClicked: {
                    Quickshell.execDetached(["wl-copy", "quickshell:" + pref.spec.name]);
                    Grove.say("Copied quickshell:" + pref.spec.name);
                }
            }
        }
    }

    Component {
        id: filesC
        PrefRow {
            title: pref.spec.title
            subtitle: pref.spec.subtitle
            first: pref.first
            activatable: true
            onActivated: Quickshell.execDetached(["sh", "-c", '[ -e "$1" ] || { mkdir -p "$(dirname "$1")"; printf "{}\\n" > "$1"; }; xdg-open "$1"', "sh", Settings.path])

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                text: "󰏌"
                color: Adw.dim
            }
        }
    }

    Component {
        id: resetC
        PrefRow {
            title: pref.spec.title
            subtitle: pref.spec.subtitle
            first: pref.first

            GroveButton {
                anchors.verticalCenter: parent.verticalCenter
                destructive: true
                label: "Reset"
                enabled: Object.keys(Settings.shell).length > 0
                onClicked: Grove.resetAll()
            }
        }
    }
}
