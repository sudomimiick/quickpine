pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import qs.common

// What's playing (any app that speaks MPRIS: Spotify, browsers, mpv…), for
// the pill on the bar. The player shown is one that's playing, else the last
// one that was, for Config.bar.mediaRecent after it paused.
Singleton {
    id: root

    property var lastPlayed: ({})     // player's dbus name → when it last played (ms)
    property double now: Date.now()

    readonly property var players: Mpris.players.values
    readonly property MprisPlayer playing: root.players.find(p => p.isPlaying) ?? null
    readonly property MprisPlayer recent: {
        let best = null;
        let at = 0;
        for (const p of root.players) {
            const t = root.lastPlayed[p.dbusName] ?? 0;
            if (t > at && root.now - t < Config.bar.mediaRecent * 1000) {
                best = p;
                at = t;
            }
        }
        return best;
    }
    readonly property MprisPlayer player: root.playing ?? root.recent
    readonly property bool shown: Config.bar.media && root.player !== null && (root.player.trackTitle ?? "") !== ""

    // "Song — Artist"
    readonly property string label: {
        const p = root.player;
        if (!p)
            return "";
        const t = String(p.trackTitle ?? "");
        const a = String(p.trackArtist ?? "");
        return a && t ? `${t} — ${a}` : t || a || String(p.identity ?? "");
    }

    function toggle() {
        if (root.player?.canTogglePlaying)
            root.player.togglePlaying();
    }

    function next() {
        if (root.player?.canGoNext)
            root.player.next();
    }

    function previous() {
        if (root.player?.canGoPrevious)
            root.player.previous();
    }

    // remember when each was last playing (a paused one stays a while)
    Timer {
        running: true
        repeat: true
        interval: 5000
        onTriggered: {
            root.now = Date.now();
            const p = root.playing;
            if (p)
                root.lastPlayed = Object.assign({}, root.lastPlayed, { [p.dbusName]: root.now });
        }
    }

    onPlayingChanged: {
        root.now = Date.now();
        if (root.playing)
            root.lastPlayed = Object.assign({}, root.lastPlayed, { [root.playing.dbusName]: root.now });
    }
}
