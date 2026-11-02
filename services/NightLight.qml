pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.common

// Night light: warmer colours in the evening, through hyprsunset (Hyprland's
// own tool, sudo pacman -S hyprsunset), which the shell starts and stops.
// Config.appearance.nightLight: "off" · "on" · "auto" (nightFrom → nightUntil).
//   qs ipc call nightlight toggle
Singleton {
    id: root

    readonly property string mode: Config.appearance.nightLight
    readonly property bool active: root.mode === "on"
        || (root.mode === "auto" && Appearance.daytime(Time.date, Config.appearance.nightFrom, Config.appearance.nightUntil))
    readonly property int temp: Math.max(1000, Math.min(6500, Config.appearance.nightTemp))
    property bool missing: false       // hyprsunset isn't installed

    function toggle() {
        Settings.set("appearance.nightLight", root.active ? "off" : "on");
    }

    // started and stopped by hand (a new warmth means starting it again)
    property bool stopping: false

    function sync() {
        if (root.active && !sunset.running) {
            sunset.command = ["hyprsunset", "--temperature", String(root.temp)];
            sunset.running = true;
        } else if (!root.active && sunset.running) {
            root.stopping = true;
            sunset.running = false;
        }
    }

    Process {
        id: sunset
        onStarted: root.missing = false
        onRunningChanged: {
            if (running)
                return;
            // stopped by us: fine; stopped by itself straight away: not installed
            if (!root.stopping && root.active)
                root.missing = true;
            root.stopping = false;
        }
    }

    onActiveChanged: root.sync()
    Component.onCompleted: root.sync()

    onTempChanged: {
        if (sunset.running) {
            root.stopping = true;
            sunset.running = false;
            again.restart();
        }
    }

    Timer {
        id: again
        interval: 250
        onTriggered: root.sync()
    }

    IpcHandler {
        target: "nightlight"

        function toggle(): void {
            root.toggle();
        }
    }
}
