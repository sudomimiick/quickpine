pragma Singleton

import QtQuick
import Quickshell

// Behaviour knobs for the whole shell. Sizes and colours live in Theme.qml.
Singleton {
    readonly property QtObject notifications: QtObject {
        readonly property real width: 24               // card width, in rem
        readonly property int timeout: Settings.pick("notifications.timeout", 6000)            // ms, normal urgency
        readonly property int timeoutLow: 3500         // ms, low urgency
        readonly property bool criticalSticky: Settings.pick("notifications.criticalSticky", true)    // critical ones stay until you click them
        readonly property bool respectAppTimeout: true // use the app's own timeout when it sends one
        readonly property int maxPopups: 4             // older popups slide into history
        readonly property int maxHistory: 60           // kept for the notification centre
        readonly property bool showHints: true         // "L close · R open" while hovering
        readonly property bool appColors: Settings.pick("notifications.appColors", false)        // tint cards with each app's brand colour (off = monochrome)
    }

    readonly property QtObject screenshot: QtObject {
        readonly property string capture: "native"        // "native" (Quickshell screencopy) or "grim" (fallback)
        readonly property string directory: Settings.pick("screenshot.directory", "")            // "" = <your Pictures folder>/Screenshots; "~/…" works
        readonly property string prefix: "Screenshot_"
        readonly property string timeFormat: "yyyyMMdd_HHmmss"
        // What Enter / click-a-window / screen / window shots do. Default: copy only —
        // the notification's Save button keeps it as a file if you want it.
        readonly property bool copy: Settings.pick("screenshot.copy", true)                 // copy to clipboard
        readonly property bool save: Settings.pick("screenshot.save", false)                // also save a file every time
        readonly property bool confirmRegion: Settings.pick("screenshot.confirmRegion", true)        // Spectacle-style: adjust, then Enter. false = capture on release (slurp-style)
        readonly property bool clickWindowCaptures: true  // click a window = capture it (Shift+click just selects it)
        readonly property bool rememberRegion: false      // start from the last region
        readonly property bool includeCursor: Settings.pick("screenshot.includeCursor", false)
        readonly property bool flash: Settings.pick("screenshot.flash", true)
        readonly property bool notify: Settings.pick("screenshot.notify", true)               // notification: click it to edit in Acorn; Save (or Show in folder) / Open / Delete
        readonly property int keepCopiesDays: 2           // copy-only shots are temp files; cleared after this many days
    }

    readonly property QtObject launcher: QtObject {
        readonly property real width: 34                // box width, in rem
        readonly property int lines: 8                  // rows on screen (fuzzel: lines)
        readonly property bool showActions: Settings.pick("launcher.showActions", true)        // desktop actions ("New Private Window") turn up when you search for them
        readonly property bool calculator: Settings.pick("launcher.calculator", true)         // "2^10", "sqrt(2)*3" → answer on top, Enter copies; "=" forces it
        readonly property bool runCommands: Settings.pick("launcher.runCommands", true)        // "> cmd" runs a shell command; Shift+Enter runs whatever you typed
        readonly property bool importFuzzelHistory: true // first start: seed launch counts from ~/.cache/fuzzel
        readonly property bool preloadIcons: true       // render every app icon once in the background after login
        // Keep the launcher's surface mapped as an invisible, click-through 1×1 pixel while
        // closed, so opening is one resize + one frame. false = create the window on every open.
        readonly property bool persistent: true
        readonly property var terminal: Settings.pick("launcher.terminal", [])              // [] = auto ($TERMINAL, then kitty/foot/…). e.g. ["kitty"], ["alacritty", "-e"]
        readonly property var launchPrefix: []          // e.g. ["uwsm", "app", "--"] or ["app2unit", "--"]
        readonly property var hidden: []                // desktop ids to never show, e.g. ["avahi-discover", "qv4l2"]
    }

    readonly property QtObject bar: QtObject {
        readonly property real height: 2.75                 // rem
        readonly property real scale: Settings.pick("bar.scale", 1.0)                   // icons and text on the bar and in its panels (1.1 = 10% bigger)
        readonly property bool corners: Settings.pick("bar.corners", false)               // round the screen's top corners under the bar
        readonly property real cornerRadius: 1.2            // rem
        readonly property bool ears: true                   // the curves where a panel meets the bar (false = square)
        readonly property bool batteryPercent: Settings.pick("bar.batteryPercent", true)         // the number next to the battery
        readonly property int workspaces: Settings.pick("bar.workspaces", 5)                 // always shown, like waybar's persistent-workspaces
        readonly property string timeFormat: Settings.pick("bar.timeFormat", "hh:mm AP")     // Qt date format: "HH:mm" for 24-hour
        readonly property string dateFormat: Settings.pick("bar.dateFormat", "ddd dd MMM")
        readonly property string windowFallback: "Let's get to work"
        readonly property bool media: Settings.pick("bar.media", true)                 // what's playing, beside the app name
        readonly property int mediaRecent: 600                                      // …kept this many seconds after it pauses
        readonly property bool clipboard: Settings.pick("bar.clipboard", true)         // the clipboard history icon
        readonly property bool tray: Settings.pick("bar.tray", true)                   // app tray icons (Discord, Steam, …); hidden when empty
        readonly property bool hoverSwitch: Settings.pick("bar.hoverSwitch", true)   // with a panel open, hovering another icon swaps to its panel
    }

    readonly property QtObject audio: QtObject {
        readonly property real step: 0.02                   // scroll on the volume icon: 2% per notch
        readonly property real keyStep: 0.05                // the volume keys, if you bind them to quickshell:volumeUp/Down
        readonly property real max: Settings.pick("audio.max", 1.0)                     // 1.5 lets you boost past 100%
    }

    readonly property QtObject brightness: QtObject {
        readonly property string device: ""                 // "" = the first in /sys/class/backlight
        readonly property real step: 0.05                   // scroll on the brightness icon
        readonly property real keyStep: 0.05                // quickshell:brightnessUp/Down
    }

    // Hyprland's own monitor scale, from the slider in the controls panel.
    readonly property QtObject display: QtObject {
        readonly property real minScale: 0.75
        readonly property real maxScale: 2.5
        readonly property int minWidth: 1000                // never scale so far the screen is narrower than this (logical px)
        // Keep your choice after a restart (it's re-applied when the shell starts and
        // whenever Hyprland reloads its config). "Reset" in the panel goes back to your config.
        readonly property bool rememberScale: Settings.pick("display.rememberScale", true)
    }

    // The little notch that shows volume or brightness when they change.
    readonly property QtObject osd: QtObject {
        readonly property bool enabled: Settings.pick("osd.enabled", true)
        readonly property int timeout: 1400                 // ms on screen after the last change
        readonly property bool showValue: Settings.pick("osd.showValue", false)             // print the number too
    }

    readonly property QtObject network: QtObject {
        readonly property var settingsApp: ["nm-connection-editor"]   // "Network settings", and Wi-Fi the panel can't join (work/uni logins)
        readonly property bool scan: true                   // look for Wi-Fi networks while the panel is open
        readonly property int maxNetworks: 5                // rows in the Wi-Fi list before it scrolls
        // With a VPN up the bar shows "󰤨 │ India": the country's name when it's this
        // short, its code otherwise ("NL" for the Netherlands).
        readonly property int countryNameMax: 7
        // Most VPNs name their connection after the server ("ProtonVPN NL#12"), which is
        // where the country comes from. For ones that don't, a command that prints a
        // two-letter country code, e.g. ["curl", "-sf", "--max-time", "5", "https://ipinfo.io/country"]
        // (that asks a web service where your traffic appears to come from). [] = never ask.
        readonly property var vpnCountryLookup: []

        // NetworkManager VPN and WireGuard profiles show up in the panel on their own.
        // VPN apps with their own command line go here:
        //   match       regex against the NetworkManager connection (or interface) the app
        //               creates — that's how the panel knows it's up
        //   connect / disconnect   what the switch runs
        //   app         optional: a button that opens the app (server picker, settings)
        // Their NetworkManager profiles are then shown as this one switch, not one per server.
        readonly property var vpnProviders: [
            {
                name: "Proton VPN",
                match: "proton",
                connect: ["protonvpn", "connect"],          // the official CLI (proton-vpn-cli); add "--country", "CH" for a country
                disconnect: ["protonvpn", "disconnect"],
                app: ["protonvpn-app"]
            }
            // { name: "Mullvad", match: "mullvad", connect: ["mullvad", "connect"], disconnect: ["mullvad", "disconnect"] },
            // { name: "Tailscale", match: "tailscale", connect: ["tailscale", "up"], disconnect: ["tailscale", "down"] },
        ]
    }

    readonly property QtObject session: QtObject {
        // The little one on top of the power menu. "" = the bundled chibi, in the shell's
        // soft colours ("~/.config/quickshell/assets/chibi-mono.svg" is the grey one).
        // Any image or GIF works: "~/Pictures/spin.gif". Set spin to "none" for a GIF that already moves.
        readonly property string avatar: Settings.pick("session.avatar", "")
        readonly property string spin: Settings.pick("session.spin", "twirl")              // "twirl" (spins on the spot) · "turn" (rotates) · "bob" · "none"
        readonly property real width: 0.18                  // share of the screen width (never more than 1/5)
        readonly property var lock: []                      // [] = Pinecone's own lock screen; or e.g. ["hyprlock"]
        readonly property var suspend: ["systemctl", "suspend"]
        readonly property var reboot: ["systemctl", "reboot"]
        readonly property var poweroff: ["systemctl", "poweroff"]
        // a Hibernate button (Grove → Power menu); or put your own command here
        readonly property var hibernate: Settings.pick("session.hibernateButton", false) ? ["systemctl", "hibernate"] : []
    }

    // Locking and the screen going off when you're away (Grove → Lock screen).
    // Nothing locks or turns off while a video plays (apps ask for that), a
    // window is fullscreen, or coffee mode (the cup in the notifications panel)
    // is on.
    readonly property QtObject idle: QtObject {
        readonly property int lockAfter: Settings.pick("idle.lockAfter", 300)           // seconds without input before locking (0 = never)
        readonly property int screenOffAfter: Settings.pick("idle.screenOffAfter", 60)  // …then the screen goes off this long after locking (0 = never)
        readonly property bool lockBeforeSleep: Settings.pick("idle.lockBeforeSleep", true) // lock when the laptop sleeps (lid, power menu)
        // the lock screen asks /etc/pam.d/<this> for the password (same as hyprlock)
        readonly property string pam: "login"
    }

    // Dark or light, for the shell and your apps (GTK, Qt through qt6ct, the
    // colour-scheme setting browsers follow) and Hyprland's window borders.
    readonly property QtObject appearance: QtObject {
        readonly property string style: Settings.pick("appearance.style", "dark")       // "dark" · "light" · "auto" (light by day)
        readonly property string lightFrom: Settings.pick("appearance.lightFrom", "07:00")
        readonly property string lightUntil: Settings.pick("appearance.lightUntil", "19:00")
        readonly property bool apps: Settings.pick("appearance.apps", true)             // GTK, Qt and the colour-scheme setting follow
        readonly property bool borders: Settings.pick("appearance.borders", true)       // Hyprland's window borders follow
        // Night light: warmer colours (hyprsunset, run by the shell). "off" · "on" · "auto" (from nightFrom until nightUntil)
        readonly property string nightLight: Settings.pick("appearance.nightLight", "off")
        readonly property string nightFrom: Settings.pick("appearance.nightFrom", "20:00")
        readonly property string nightUntil: Settings.pick("appearance.nightUntil", "06:30")
        readonly property int nightTemp: Settings.pick("appearance.nightTemp", 4000)      // kelvin: lower = warmer (6500 = none)
    }

    // Wallpapers: SUPER+SHIFT+W opens the picker (← → to choose, Enter to set).
    // Three kinds, each with its own folder; the picker switches between them.
    // Everything here can also be changed in Grove, the settings app (what you
    // change there wins, see Settings.qml).
    readonly property QtObject wallpaper: QtObject {
        // Still: pictures, looked through 3 folders deep
        readonly property string directory: Settings.pick("wallpaper.directory", "~/Pictures/Wallpapers/Still")
        // Canopy: your own pictures that move in depth with the cursor. Portraits,
        // anime art and landscapes work best; flat graphics and text don't.
        readonly property string canopyDirectory: Settings.pick("wallpaper.canopyDirectory", "~/Pictures/Wallpapers/Canopy")
        // Brook: ready-made video loops (mp4, webm, mkv, mov), played muted, and
        // only on a workspace that's empty or holds just `depth.apps` (like Canopy)
        readonly property string brookDirectory: Settings.pick("wallpaper.brookDirectory", "~/Pictures/Wallpapers/Brook")
        // The shell draws the wallpaper itself (that's what makes the transition
        // possible). false = leave it to hyprpaper/swww/… and only run onChange.
        readonly property bool draw: true
        readonly property string transition: Settings.pick("wallpaper.transition", "split") // "split" (the screen opens in the middle) · "fade" · "none"
        readonly property int duration: Settings.pick("wallpaper.duration", 750)             // ms
        // Run after every change; "%f" becomes the picture. For colour schemes or your
        // lock screen, e.g. ["matugen", "image", "%f"] or ["swww", "img", "%f"] with draw: false.
        readonly property var onChange: []
        readonly property int thumbnailSize: 512         // px; cached in ~/.cache/quickshell/…/wallpapers
        // "Glass": the bar, panels, power menu and launcher let the wallpaper show
        // through. "auto" = while the wallpaper is Canopy or Brook · "on" · "off".
        // The Glass chip in the display panel (or quickshell:glass) flips it until
        // you next switch between Still, Canopy and Brook.
        readonly property string glassMode: Settings.pick("wallpaper.glassMode", "auto")
        // how solid they stay while see-through: 1 = not see-through at all. Text
        // stays fully solid. For blur behind them, see Grove → Glass.
        readonly property real glass: Settings.pick("wallpaper.glass", 0.75)
        readonly property bool glassBar: Settings.pick("wallpaper.glassBar", true)           // the bar, its panels and the power menu
        readonly property bool glassLauncher: Settings.pick("wallpaper.glassLauncher", true) // Sprout, the launcher

        // How Canopy moves (the depth wallpaper). It only moves on screens whose
        // workspace is empty or holds nothing but `apps`, and never under a
        // fullscreen window; otherwise it eases back to a still picture.
        readonly property QtObject depth: QtObject {
            // The view swings round the subject as the cursor moves: far things go
            // with it, nearer ones a little against it (as in NextKde).
            readonly property real swing: Settings.pick("depth.swing", 4)                  // degrees left/right at the screen's edge (2 subtle … 6 strong)
            readonly property real vertical: Settings.pick("depth.vertical", 0.75)         // up/down swing, compared with left/right
            readonly property real subjectMove: Settings.pick("depth.subjectMove", 0.005)  // the subject's own small move against the camera, share of the screen
            readonly property real zoom: Settings.pick("depth.zoom", 1.08)                 // enlarged this much so the edges never show (raised if the swing needs it)
            readonly property int smoothing: Settings.pick("depth.smoothing", 450)         // ms the picture takes to catch up with the cursor
            readonly property real sensitivity: Settings.pick("depth.sensitivity", 1.6)    // how much small cursor moves count (1 = evenly)
            readonly property bool invert: Settings.pick("depth.invert", false)            // true: the background moves against the cursor
            readonly property string idle: Settings.pick("depth.idle", "stay")             // when the cursor rests: "stay" where it is · "centre": drift back
            readonly property int idleAfter: Settings.pick("depth.idleAfter", 8000)        // ms of rest before "centre"
            readonly property var apps: Settings.pick("depth.apps", ["Alacritty"])         // windows it keeps moving behind (app ids, see hyprctl clients)
            // Find the subject with a second model (IS-Net, ~179 MB, downloaded once):
            // clean outlines down to strands of hair. false = cut by depth alone.
            readonly property bool separator: Settings.pick("depth.separator", true)
            readonly property int pollMs: Settings.pick("depth.pollMs", 33)                // how often the cursor is read while it moves (ms)
        }
    }

    // Grove → General
    readonly property QtObject general: QtObject {
        readonly property real scrollSpeed: Settings.pick("general.scrollSpeed", 1.0)  // lists and pages: 2 = twice as far per wheel notch / swipe
        readonly property real animations: Settings.pick("general.animations", 1.0)    // 1.5 relaxed · 1 normal · 0.6 quick · 0 off
    }

    readonly property QtObject scaling: QtObject {
        readonly property string mode: "auto"          // "auto" = smart scaling, "fixed" = Hyprland's scale only
        readonly property real userScale: Settings.pick("scaling.userScale", 1.0)   // global multiplier on top of everything
        readonly property var overrides: ({})          // per monitor, e.g. ({ "HDMI-A-1": 1.1 })
    }
}
