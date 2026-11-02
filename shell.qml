//@ pragma IconTheme Adwaita
// ↑ the icon theme for app icons in notifications, the tray and the launcher
//   (Papirus-Dark, breeze-dark, …: any folder in /usr/share/icons). The
//   installer sets it to your GTK icon theme. Must stay the first line.
import QtQuick
import Quickshell
import qs.common
import qs.services
import qs.modules.notifications
import qs.modules.screenshot
import qs.modules.launcher
import qs.modules.frame
import qs.modules.osd
import qs.modules.wallpaper
import qs.modules.acorn
import qs.modules.grove
import qs.modules.lock

ShellRoot {
    // ── first: what you see the moment you log in ───────────────────────────
    // Quickshell compiles every file each time it starts, so the less that's
    // built before the first frame, the sooner the wallpaper and bar appear.
    Wallpapers {}
    Frames {}
    // up from the start: a shell restarted on a locked session takes the lock back at once
    LockScreen {}
    // whether the bar is see-through is known before its first frame
    readonly property bool glass: Appearance.glass

    // ── then, a moment later, everything that waits for you to do something ─
    LazyLoader {
        id: later

        Scope {
            // Singletons start on first use; these must be up even before you use
            // them: the notification daemon owns D-Bus, the launcher indexes apps,
            // and they all register the global shortcuts Hyprland binds to.
            // (Audio, Brightness: volume/brightness keys; Osd: the pop-up;
            // DisplayScale: puts your remembered scale back)
            readonly property var services: [Notifs, Screenshot, Scaling, Launcher, Drawers, Session, Audio, Brightness, Osd, DisplayScale, Wallpaper, Acorn, Grove, Idle, Appearance, NightLight, Clipboard, DefaultApps]

            OsdWindows {}
            NotificationPopups {}
            ScreenshotOverlay {}
            AppLauncher {}
            AcornWindow {}
            GroveWindow {}
        }
    }

    Timer {
        running: true
        interval: 150 // after the bar's first frame
        onTriggered: later.active = true
    }
}
