pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.Pam
import qs.common

// The lock screen's state and password check (modules/lock draws it).
//
// Locking uses Wayland's session lock, the same as hyprlock: while locked the
// compositor shows nothing but the lock screen, and if the shell died the
// screens would stay locked (black), never open. Hyprland is told to let a
// restarted shell take the lock back (misc.allow_session_lock_restore), and
// the shell does that by itself when it starts on a locked session. Stuck
// anyway? Ctrl+Alt+F3, log in, and run: qs -d -n (with WAYLAND_DISPLAY and
// HYPRLAND_INSTANCE_SIGNATURE of your session), or reboot.
//
// The password goes to PAM (/etc/pam.d/login, as hyprlock), so it's your
// login password, with the same limits on wrong tries.
//
//   qs ipc call lock lock
//   hl.bind("SUPER + L", hl.dsp.global("quickshell:lock"))
//   loginctl lock-session      (anything that asks logind to lock, too)
Singleton {
    id: root

    property bool locked: false
    property string password: ""       // typed so far (shared by every screen's field)
    property string state: ""          // "" · "checking" · "wrong" · "error"
    property string message: ""        // what PAM said, when it's worth showing
    property int shakes: 0             // bumps on a wrong password (the field shakes)

    function lock() {
        if (root.locked)
            return;
        Drawers.close();
        root.password = "";
        root.state = "";
        root.message = "";
        root.locked = true;
    }

    // the lock screen's Enter
    function submit() {
        if (!root.locked || pam.active || root.password === "")
            return;
        root.state = "checking";
        root.message = "";
        if (!pam.start()) {
            root.state = "error";
            root.message = "Couldn't ask PAM for the password";
        }
    }

    function clear() {
        if (pam.active)
            return;
        root.password = "";
        root.state = "";
    }

    PamContext {
        id: pam
        config: Config.idle.pam

        onPamMessage: {
            if (pam.responseRequired) {
                pam.respond(root.password);
            } else if (pam.message) {
                root.message = pam.message;
            }
        }
        onCompleted: result => {
            root.password = "";
            if (result === PamResult.Success) {
                root.state = "";
                root.message = "";
                root.locked = false;
                Hypr.dpms(true);
            } else if (result === PamResult.Failed) {
                root.state = "wrong";
                root.shakes += 1;
            } else {
                root.state = "error";
                if (!root.message)
                    root.message = result === PamResult.MaxTries ? "Too many tries. Wait a moment." : "Couldn't check the password";
                root.shakes += 1;
            }
        }
    }

    // ── logind: "lock now" (loginctl lock-session) and "about to sleep" ─────
    Process {
        id: logind
        running: true
        command: ["gdbus", "monitor", "--system", "--dest", "org.freedesktop.login1"]
        stdout: SplitParser {
            onRead: line => {
                if (/\.Session\.Lock \(\)/.test(line))
                    root.lock();
                else if (/PrepareForSleep \(true/.test(line) && Config.idle.lockBeforeSleep)
                    root.lock();
            }
        }
        // gdbus missing or the bus restarted: try again now and then
        onExited: retry.restart()
    }

    Timer {
        id: retry
        interval: 30000
        onTriggered: logind.running = true
    }

    // ── a shell restarted on a locked session takes the lock back ──────────
    Component.onCompleted: {
        Hypr.setOption("misc.allow_session_lock_restore", "true", "true");
        relock.running = true;
    }

    // a reload of Hyprland's config forgets it: say it again
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "configreloaded")
                Hypr.setOption("misc.allow_session_lock_restore", "true", "true");
        }
    }

    Process {
        id: relock
        command: ["hyprctl", "locked"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (/^\s*true/.test(text))
                    root.lock();
            }
        }
    }

    GlobalShortcut {
        name: "lock"
        description: "Lock the screen"
        onPressed: root.lock()
    }

    IpcHandler {
        target: "lock"

        function lock(): void {
            root.lock();
        }
        function isLocked(): bool {
            return root.locked;
        }
    }
}
