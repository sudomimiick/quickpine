pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.common

// When you step away: lock after Config.idle.lockAfter, and turn the screens
// off Config.idle.screenOffAfter later (or that long after you lock by hand).
// Any input turns them back on.
//
// Nothing happens while:
//  · an app asks the compositor to stay awake (browsers and video players do
//    while a video plays),
//  · a window is fullscreen (a film, a game),
//  · coffee mode is on (the cup in the notifications panel; it's off again
//    after a restart).
//
//   qs ipc call idle toggleCoffee | setCoffee true
Singleton {
    id: root

    property bool coffee: false

    readonly property bool fullscreen: Hyprland.monitors.values.some(m => m.activeWorkspace?.hasFullscreen ?? false)
    readonly property bool awake: root.coffee || root.fullscreen
    property bool screensOff: false

    // unlocked: counts towards locking
    IdleMonitor {
        enabled: Config.idle.lockAfter > 0 && !Lock.locked && !root.awake
        timeout: Math.max(10, Config.idle.lockAfter)
        respectInhibitors: true
        onIsIdleChanged: {
            if (isIdle)
                Lock.lock();
        }
    }

    // locked: counts towards the screens going off
    IdleMonitor {
        enabled: Config.idle.screenOffAfter > 0 && Lock.locked
        timeout: Math.max(5, Config.idle.screenOffAfter)
        respectInhibitors: true
        onIsIdleChanged: {
            root.screensOff = isIdle;
            Hypr.dpms(!isIdle);
        }
    }

    // unlocked or not: the screens come back the moment anything happens
    Connections {
        target: Lock
        function onLockedChanged() {
            if (!Lock.locked && root.screensOff) {
                root.screensOff = false;
                Hypr.dpms(true);
            }
        }
    }

    IpcHandler {
        target: "idle"

        function toggleCoffee(): bool {
            root.coffee = !root.coffee;
            return root.coffee;
        }
        function setCoffee(value: bool): void {
            root.coffee = value;
        }
    }
}
