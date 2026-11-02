pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Bluetooth

// Bluetooth (BlueZ over D-Bus): the adapter switch, your devices, pairing,
// forgetting, and pairing again when a device won't reconnect (it was used
// with another computer and dropped this one's key).
Singleton {
    id: root

    readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter
    readonly property bool available: !!adapter
    readonly property bool enabled: adapter?.enabled ?? false
    readonly property bool scanning: adapter?.discovering ?? false

    readonly property var all: root.toArray(Bluetooth.devices.values)
    readonly property var connected: all.filter(d => d.connected)
    readonly property var first: connected.length ? connected[0] : null
    readonly property string label: first ? root.nameOf(first) + (first.batteryAvailable ? ` · ${Math.round(first.battery * 100)}%` : "") : ""

    // connected first, then the ones you've paired, then (while scanning) new ones
    readonly property var list: root.sorted(all, scanning)

    function sorted(devices, includeNew) {
        const rank = d => d.connected ? 0 : d.paired ? 1 : 2;
        return devices.filter(d => (d.paired || d.connected || includeNew) && root.nameOf(d) !== "")
                      .sort((a, b) => rank(a) - rank(b) || root.nameOf(a).localeCompare(root.nameOf(b)));
    }

    function toArray(list) {
        const out = [];
        for (let i = 0; i < (list?.length ?? 0); i++)
            out.push(list[i]);
        return out;
    }

    function nameOf(d) {
        return d ? (d.name || d.deviceName || "") : "";
    }

    // a glyph from the icon name BlueZ gives the device ("audio-headset", "input-mouse", …)
    function glyphFor(d) {
        const i = String(d?.icon ?? "");
        if (/headset/.test(i))
            return "󰋎";
        if (/headphone/.test(i))
            return "󰋋";
        if (/audio|speaker/.test(i))
            return "󰓃";
        if (/mouse/.test(i))
            return "󰍽";
        if (/keyboard/.test(i))
            return "󰌌";
        if (/gaming|joystick/.test(i))
            return "󰊗";
        if (/tablet/.test(i))
            return "󰓶";
        if (/phone/.test(i))
            return "󰄜";
        if (/computer|laptop/.test(i))
            return "󰌢";
        if (/watch/.test(i))
            return "󰖉";
        if (/display|video/.test(i))
            return "󰔂";
        return "󰂯";
    }

    function status(d) {
        if (root.repairing !== "" && root.repairing === d.address)
            return d.pairing ? "Pairing…" : "Put it in pairing mode…";
        if (d.address && root.failed[d.address] && !d.connected)
            return "Won't connect · pair again?";
        if (d.state === BluetoothDeviceState.Connecting)
            return "Connecting…";
        if (d.state === BluetoothDeviceState.Disconnecting)
            return "Disconnecting…";
        if (d.pairing)
            return "Pairing…";
        if (d.connected)
            return d.batteryAvailable ? `Connected · ${Math.round(d.battery * 100)}%` : "Connected";
        return d.paired ? "Paired" : "New";
    }

    function setEnabled(value) {
        if (root.adapter)
            root.adapter.enabled = value;
    }

    function setScanning(value) {
        if (root.adapter && root.enabled)
            root.adapter.discovering = value;
    }

    // click on a device: connect / disconnect, or pair (and trust) a new one
    function activate(d) {
        if (d.connected) {
            d.disconnect();
        } else if (d.paired) {
            root.trying = d.address;
            tryTimer.restart();
            d.connect();
        } else {
            d.trusted = true;
            d.pair();
        }
    }

    // ── forgetting, and pairing again ───────────────────────────────────────
    property var failed: ({})        // address → true: a connect that came to nothing
    property string trying: ""       // the device being connected
    property string repairing: ""    // the device being forgotten and paired again

    function byAddress(addr) {
        return root.all.find(d => d.address === addr) ?? null;
    }

    function mark(addr, value) {
        const f = Object.assign({}, root.failed);
        if (value)
            f[addr] = true;
        else
            delete f[addr];
        root.failed = f;
    }

    function forget(d) {
        if (!d)
            return;
        root.mark(d.address, false);
        if (root.repairing === d.address)
            root.repairing = "";
        d.forget();
    }

    // Forget it, look for it again, and pair, trust and connect it as soon as it
    // shows up (the device has to be in pairing mode).
    function repair(d) {
        if (!d || !root.enabled)
            return;
        root.mark(d.address, false);
        root.repairing = d.address;
        d.forget();
        root.setScanning(true);
        repairTimer.restart();
    }

    function repairStep() {
        const d = root.byAddress(root.repairing);
        if (!d || d.pairing)
            return;
        if (d.connected || (d.paired && d.state === BluetoothDeviceState.Connecting))
            return root.repairDone();
        if (d.paired) {
            d.connect();
        } else {
            d.trusted = true;
            d.pair();
        }
    }

    function repairDone() {
        root.repairing = "";
        repairTimer.stop();
        root.setScanning(false);
    }

    // a connect that hasn't happened after a while counts as failed
    Timer {
        id: tryTimer
        interval: 12000
        onTriggered: {
            const d = root.byAddress(root.trying);
            if (d && !d.connected)
                root.mark(d.address, true);
            root.trying = "";
        }
    }

    // while pairing again: check every second, give up after a minute
    Timer {
        id: repairTimer
        interval: 1000
        repeat: true
        property int ticks: 0
        onTriggered: {
            ticks += 1;
            const d = root.byAddress(root.repairing);
            if (ticks > 60 || (d && d.connected)) {
                ticks = 0;
                root.repairDone();
                return;
            }
            if (ticks > 2) // give BlueZ a moment to drop the old pairing
                root.repairStep();
        }
        onRunningChanged: if (running) ticks = 0
    }

    // a device that connects is fine again
    onConnectedChanged: {
        for (const d of root.connected)
            if (root.failed[d.address])
                root.mark(d.address, false);
    }
}
