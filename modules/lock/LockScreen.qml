import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

// The lock screen (see services/Lock.qml): one surface per screen while
// locked, each the blurred, darkened wallpaper with the clock and a slim field
// for the password.
Scope {
    WlSessionLock {
        locked: Lock.locked

        WlSessionLockSurface {
            id: surface
            color: "#0b0b0e"

            LockSurface {
                anchors.fill: parent
            }
        }
    }
}
