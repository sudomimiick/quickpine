import QtQuick

// What Grove shows, as data: pages (the list on the left), each a few groups
// of rows. A row is one setting (or a button):
//   key       Config's name for it (see Settings.qml)
//   type      switch · combo · segmented · slider · spin · entry · folder,
//             or a special one: kind (the wallpaper kind) · depth (Canopy's
//             state) · hyprmod · blurRule · shortcut · files · resetAll ·
//             gtkWarning · lockNow · nightMissing · appsMissing ·
//             defaultApp (with kind: which app opens it, DefaultApps.qml)
//   title, subtitle
//   combo     options: [[value, label], …]
//   slider    min, max, step; the value shown × scale with `decimals` and
//             `unit`, or `ends: ["Subtle", "Strong"]` in place of a number
//   spin      min, max, step, unit
//   needs     another key that has to be on (or [key, value], "!value" = not it)
QtObject {
    readonly property var list: [
        {
            id: "general",
            title: "General",
            glyph: "󰘮",
            keywords: "general scroll speed scrolling wheel touchpad fast slow animation animations motion speed quick relaxed off reduce size scale interface bigger smaller zoom hover panels",
            groups: [
                {
                    title: "Motion",
                    rows: [
                        { key: "general.scrollSpeed", type: "slider", title: "Scroll speed", subtitle: "Lists, panels and Grove", min: 0.5, max: 3, step: 0.25, ends: ["Slow", "Fast"] },
                        { key: "general.animations", type: "segmented", title: "Animations", subtitle: "Panels, pop-ups, the power menu", options: [[1.5, "Relaxed"], [1, "Normal"], [0.6, "Quick"], [0, "Off"]] }
                    ]
                },
                {
                    title: "Size",
                    rows: [
                        { key: "scaling.userScale", type: "slider", title: "Everything", subtitle: "The whole shell; the bar and panels alone are in Appearance", min: 0.8, max: 1.5, step: 0.05, scale: 100, unit: "%" }
                    ]
                },
                {
                    title: "Panels",
                    rows: [
                        { key: "bar.hoverSwitch", type: "switch", title: "Switch panels on hover", subtitle: "With a panel open, pointing at another icon opens its panel" }
                    ]
                }
            ]
        },
        {
            id: "wallpaper",
            title: "Wallpaper",
            glyph: "󰥶",
            keywords: "background picture video still canopy brook depth parallax folder transition",
            groups: [
                {
                    title: "",
                    rows: [
                        { type: "kind", title: "Kind" },
                        { key: "wallpaper.transition", type: "combo", title: "When it changes", options: [["split", "Split open"], ["fade", "Fade"], ["none", "Instantly"]] }
                    ]
                },
                {
                    title: "Folders",
                    description: "Each kind has its own. The picker (Super + Shift + W) shows the one in use.",
                    rows: [
                        { key: "wallpaper.directory", type: "folder", title: "Still", subtitle: "Pictures" },
                        { key: "wallpaper.canopyDirectory", type: "folder", title: "Canopy", subtitle: "Your pictures, moving in depth with the cursor" },
                        { key: "wallpaper.brookDirectory", type: "folder", title: "Brook", subtitle: "Video loops (mp4, webm, mkv, mov)" }
                    ]
                },
                {
                    title: "Canopy",
                    description: "How depth wallpapers move. They only move on an empty workspace.",
                    rows: [
                        { type: "depth", title: "Now" },
                        { key: "depth.swing", type: "slider", title: "Movement", min: 1, max: 8, step: 0.5, ends: ["Subtle", "Strong"] },
                        { key: "depth.smoothing", type: "slider", title: "Smoothness", min: 100, max: 1500, step: 50, ends: ["Quick", "Slow"] },
                        { key: "depth.apps", type: "entry", title: "Keep moving behind these apps", subtitle: "App ids, comma-separated", list: true },
                        { key: "depth.separator", type: "switch", title: "Precise outlines", subtitle: "Finds the subject down to strands of hair. Downloads a 179 MB model once." }
                    ]
                }
            ]
        },
        {
            id: "appearance",
            title: "Appearance",
            glyph: "󰸌",
            keywords: "night light warm hyprsunset blue light dark light theme style mode night day automatic gtk qt borders glass transparency transparent see-through blur size scale corners rounded",
            groups: [
                {
                    title: "Style",
                    rows: [
                        { key: "appearance.style", type: "segmented", title: "Dark or light", options: [["dark", "Dark"], ["light", "Light"], ["auto", "Automatic"]] },
                        { key: "appearance.lightFrom", type: "combo", title: "Light from", needs: ["appearance.style", "auto"], options: [["05:00", "5:00"], ["06:00", "6:00"], ["07:00", "7:00"], ["08:00", "8:00"], ["09:00", "9:00"]] },
                        { key: "appearance.lightUntil", type: "combo", title: "Dark from", needs: ["appearance.style", "auto"], options: [["16:00", "16:00"], ["17:00", "17:00"], ["18:00", "18:00"], ["19:00", "19:00"], ["20:00", "20:00"], ["21:00", "21:00"]] },
                        { key: "appearance.apps", type: "switch", title: "Apps follow", subtitle: "GTK and Qt apps, and Firefox, Chromium and others that follow the system" },
                        { key: "appearance.borders", type: "switch", title: "Window borders follow", subtitle: "Hyprland's borders in QuickPine's colours. Off: your config's own." },
                        { type: "gtkWarning", title: "GTK apps can't follow", subtitle: "Your Hyprland config sets GTK_THEME, which wins over everything. Remove that hl.env line and log in again." }
                    ]
                },
                {
                    title: "Night light",
                    description: "Warmer colours, easier on the eyes in the evening.",
                    rows: [
                        { key: "appearance.nightLight", type: "segmented", title: "Night light", options: [["off", "Off"], ["on", "On"], ["auto", "Automatic"]] },
                        { key: "appearance.nightFrom", type: "combo", title: "From", needs: ["appearance.nightLight", "auto"], options: [["18:00", "18:00"], ["19:00", "19:00"], ["20:00", "20:00"], ["21:00", "21:00"], ["22:00", "22:00"]] },
                        { key: "appearance.nightUntil", type: "combo", title: "Until", needs: ["appearance.nightLight", "auto"], options: [["05:00", "5:00"], ["06:00", "6:00"], ["06:30", "6:30"], ["07:00", "7:00"], ["08:00", "8:00"]] },
                        { key: "appearance.nightTemp", type: "slider", title: "Warmth", min: 2500, max: 6000, step: 100, ends: ["Warm", "Mild"], needs: ["appearance.nightLight", "!off"] },
                        { type: "nightMissing", title: "Needs hyprsunset", subtitle: "Hyprland's night light tool isn't installed: sudo pacman -S hyprsunset" }
                    ]
                },
                {
                    title: "Glass",
                    description: "Let the wallpaper show through the bar, its panels, the power menu and the launcher.",
                    rows: [
                        { key: "wallpaper.glassMode", type: "combo", title: "See-through", options: [["auto", "With moving wallpapers"], ["on", "Always"], ["off", "Never"]] },
                        { key: "wallpaper.glass", type: "slider", title: "Strength", min: 0.35, max: 1, step: 0.05, ends: ["Clear", "Solid"], needs: ["wallpaper.glassMode", "!off"] },
                        { key: "wallpaper.glassBar", type: "switch", title: "Bar and panels", needs: ["wallpaper.glassMode", "!off"] },
                        { key: "wallpaper.glassLauncher", type: "switch", title: "Launcher", needs: ["wallpaper.glassMode", "!off"] },
                        { type: "blurRule", title: "Blur behind the glass", subtitle: "Hyprland does the blur: copy the rule into your config, or add it in HyprMod (Layer rules)." }
                    ]
                },
                {
                    title: "Size",
                    rows: [
                        { key: "bar.scale", type: "slider", title: "Bar and panels", min: 0.8, max: 1.4, step: 0.05, scale: 100, unit: "%" },
                        { key: "bar.corners", type: "switch", title: "Rounded screen corners", subtitle: "Under the bar" }
                    ]
                }
            ]
        },
        {
            id: "bar",
            title: "Bar",
            glyph: "󱔓",
            keywords: "clock time 24-hour date battery percentage workspaces tray icons",
            groups: [
                {
                    title: "Clock",
                    rows: [
                        { key: "bar.timeFormat", type: "combo", title: "Time", options: [["hh:mm AP", "12-hour (6:22 PM)"], ["HH:mm", "24-hour (18:22)"]] },
                        { key: "bar.dateFormat", type: "combo", title: "Date", options: [["ddd dd MMM", "Sun 01 Nov"], ["ddd d MMMM", "Sun 1 November"], ["dd/MM", "01/11"], ["MM/dd", "11/01"]] }
                    ]
                },
                {
                    title: "Shown",
                    rows: [
                        { key: "bar.workspaces", type: "spin", title: "Workspaces always shown", min: 1, max: 10, step: 1 },
                        { key: "bar.batteryPercent", type: "switch", title: "Battery percentage" },
                        { key: "bar.media", type: "switch", title: "What's playing", subtitle: "A small pill beside the app name, while music or a video plays" },
                        { key: "bar.clipboard", type: "switch", title: "Clipboard history", subtitle: "Everything you copied, a click to copy it again" },
                        { key: "bar.tray", type: "switch", title: "App icons (tray)", subtitle: "Discord, Steam and others. Right-click one for its menu and Close." }
                    ]
                }
            ]
        },
        {
            id: "apps",
            title: "Default Apps",
            glyph: "󰀻",
            keywords: "default apps applications open with opens browser web links mail email files folders file manager text editor code markdown md pdf documents reader pictures images photos viewer videos movies player music audio songs archives zip mime xdg-open",
            groups: [
                {
                    title: "",
                    description: "What opens when you open a link or a file. Pick from the apps that say they can, or any app with Other app…",
                    rows: [
                        { kind: "browser", type: "defaultApp", title: "Web", subtitle: "Links" },
                        { kind: "mail", type: "defaultApp", title: "Mail", subtitle: "Email addresses" },
                        { kind: "files", type: "defaultApp", title: "Files", subtitle: "Folders" },
                        { type: "appsMissing", title: "Needs gio", subtitle: "It comes with glib2: sudo pacman -S glib2" }
                    ]
                },
                {
                    title: "Documents",
                    rows: [
                        { kind: "text", type: "defaultApp", title: "Text and code", subtitle: ".txt, .json, .sh, .py, .log…" },
                        { kind: "markdown", type: "defaultApp", title: "Markdown", subtitle: ".md" },
                        { kind: "pdf", type: "defaultApp", title: "PDF" },
                        { kind: "archives", type: "defaultApp", title: "Archives", subtitle: ".zip, .tar, .7z, .rar…" }
                    ]
                },
                {
                    title: "Media",
                    rows: [
                        { kind: "images", type: "defaultApp", title: "Pictures" },
                        { kind: "video", type: "defaultApp", title: "Videos" },
                        { kind: "audio", type: "defaultApp", title: "Music and audio" }
                    ]
                }
            ]
        },
        {
            id: "notifications",
            title: "Notifications",
            glyph: "󰂜",
            keywords: "notification popup timeout duration critical colours colors",
            groups: [
                {
                    title: "",
                    rows: [
                        { key: "notifications.timeout", type: "slider", title: "Show pop-ups for", min: 2000, max: 15000, step: 500, scale: 0.001, decimals: 1, unit: " s" },
                        { key: "notifications.criticalSticky", type: "switch", title: "Urgent ones stay until clicked" },
                        { key: "notifications.appColors", type: "switch", title: "App colours", subtitle: "Tint each card with its app's colour" }
                    ]
                }
            ]
        },
        {
            id: "launcher",
            title: "Launcher",
            glyph: "󱓟",
            keywords: "sprout launcher apps calculator commands terminal search",
            groups: [
                {
                    title: "Sprout",
                    description: "Open it with Super + D (or the logo on the bar).",
                    rows: [
                        { key: "launcher.calculator", type: "switch", title: "Calculator", subtitle: "Type a sum like 2^10; Enter copies the answer" },
                        { key: "launcher.runCommands", type: "switch", title: "Run commands", subtitle: "Start with > to run a command" },
                        { key: "launcher.showActions", type: "switch", title: "App actions", subtitle: "Like “New Private Window”, when you search for them" },
                        { key: "launcher.terminal", type: "entry", title: "Terminal for terminal apps", subtitle: "Empty: found by itself", list: true, words: true }
                    ]
                }
            ]
        },
        {
            id: "screenshots",
            title: "Screenshots",
            glyph: "󰵝",
            keywords: "screenshot print screen capture clipboard save folder cursor flash acorn",
            groups: [
                {
                    title: "After taking one",
                    rows: [
                        { key: "screenshot.copy", type: "switch", title: "Copy to the clipboard" },
                        { key: "screenshot.save", type: "switch", title: "Save it as a file", subtitle: "Otherwise only when you press Save on its notification" },
                        { key: "screenshot.directory", type: "folder", title: "Folder", subtitle: "Empty: Pictures/Screenshots", allowEmpty: true },
                        { key: "screenshot.notify", type: "switch", title: "Notification", subtitle: "Click it to edit in Acorn" }
                    ]
                },
                {
                    title: "Taking it",
                    rows: [
                        { key: "screenshot.confirmRegion", type: "switch", title: "Adjust before capturing", subtitle: "Off: captures as soon as you let go" },
                        { key: "screenshot.includeCursor", type: "switch", title: "Include the cursor" },
                        { key: "screenshot.flash", type: "switch", title: "Flash" }
                    ]
                }
            ]
        },
        {
            id: "sound",
            title: "Sound and display",
            glyph: "󰕾",
            keywords: "volume louder 100 boost pop-up osd brightness display scale",
            groups: [
                {
                    title: "",
                    rows: [
                        { key: "audio.max", type: "switch", title: "Allow volume above 100%", on: 1.5, off: 1.0 },
                        { key: "osd.enabled", type: "switch", title: "Volume and brightness pop-up" },
                        { key: "osd.showValue", type: "switch", title: "Show the number in it", needs: "osd.enabled" },
                        { key: "display.rememberScale", type: "switch", title: "Keep the display scale", subtitle: "The one you pick in the controls panel, after a restart" }
                    ]
                }
            ]
        },
        {
            id: "lock",
            title: "Lock screen",
            glyph: "󰍁",
            keywords: "lock screen idle away timeout screen off blank sleep suspend coffee caffeine password",
            groups: [
                {
                    title: "When you're away",
                    description: "Not while a video plays, a window is fullscreen, or coffee mode (the cup in the notifications panel) is on.",
                    rows: [
                        { key: "idle.lockAfter", type: "combo", title: "Lock after", options: [[60, "1 minute"], [120, "2 minutes"], [300, "5 minutes"], [600, "10 minutes"], [900, "15 minutes"], [1800, "30 minutes"], [0, "Never"]] },
                        { key: "idle.screenOffAfter", type: "combo", title: "Then the screen goes off", subtitle: "Also this long after you lock it yourself", options: [[15, "After 15 seconds"], [30, "After 30 seconds"], [60, "After 1 minute"], [120, "After 2 minutes"], [300, "After 5 minutes"], [0, "Never"]] },
                        { key: "idle.lockBeforeSleep", type: "switch", title: "Lock when the laptop sleeps", subtitle: "Closing the lid, or Sleep in the power menu" }
                    ]
                },
                {
                    title: "",
                    rows: [
                        { type: "lockNow", title: "Lock now", subtitle: "Or Super + L if you bind quickshell:lock" }
                    ]
                }
            ]
        },
        {
            id: "power",
            title: "Power menu",
            glyph: "󰐥",
            keywords: "power menu session avatar picture gif chibi animation hibernate",
            groups: [
                {
                    title: "",
                    rows: [
                        { key: "session.avatar", type: "folder", title: "Picture", subtitle: "Any image or GIF. Empty: the chibi", file: true, allowEmpty: true },
                        { key: "session.spin", type: "combo", title: "Its animation", options: [["twirl", "Twirl"], ["turn", "Turn"], ["bob", "Bob"], ["none", "None"]] },
                        { key: "session.hibernateButton", type: "switch", title: "Hibernate button" }
                    ]
                }
            ]
        },
        {
            id: "hyprland",
            title: "Hyprland",
            glyph: "󱃲",
            keywords: "hyprland hyprmod windows gaps animations keyboard shortcuts keybinds monitors input mouse touchpad",
            groups: [
                {
                    title: "",
                    rows: [
                        { type: "hyprmod", title: "Hyprland settings", subtitle: "Windows, animations, keyboard shortcuts, monitors, mouse and touchpad… with undo and profiles, in HyprMod" }
                    ]
                },
                {
                    title: "QuickPine's shortcuts",
                    description: "Bind them in HyprMod (Keybinds → a global shortcut) or your config: hl.bind(\"SUPER + D\", hl.dsp.global(\"quickshell:launcher\"))",
                    rows: [
                        { type: "shortcut", name: "launcher", title: "Launcher" },
                        { type: "shortcut", name: "notifications", title: "Calendar and notifications" },
                        { type: "shortcut", name: "network", title: "Battery, Wi-Fi and VPN" },
                        { type: "shortcut", name: "controls", title: "Display, sound and Bluetooth" },
                        { type: "shortcut", name: "wallpaper", title: "Wallpaper picker" },
                        { type: "shortcut", name: "session", title: "Power menu" },
                        { type: "shortcut", name: "glass", title: "See-through bar on or off" },
                        { type: "shortcut", name: "lock", title: "Lock the screen" },
                        { type: "shortcut", name: "theme", title: "Dark or light" },
                        { type: "shortcut", name: "grove", title: "Grove (these settings)" }
                    ]
                }
            ]
        },
        {
            id: "about",
            title: "About",
            glyph: "󰋽",
            keywords: "about reset defaults file json",
            groups: [
                {
                    title: "",
                    rows: [
                        { type: "files", title: "Your settings", subtitle: "~/.config/quickpine/settings.json" },
                        { type: "resetAll", title: "Reset everything", subtitle: "Every setting here back to its default (Undo still works)" }
                    ]
                }
            ]
        }
    ]

    // the sidebar's sections
    readonly property var sections: [["general", "wallpaper", "appearance", "bar"], ["apps", "notifications", "launcher", "screenshots", "sound", "lock", "power"], ["hyprland", "about"]]
}
