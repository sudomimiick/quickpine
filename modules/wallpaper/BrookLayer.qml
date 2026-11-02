import QtQuick
import QtMultimedia
import Quickshell
import Quickshell.Hyprland
import qs.services

// Brook on one screen: the wallpaper's video loop, muted, over its poster (a
// still of its first frame, which the split transition uses). It plays only
// while the workspace is empty or holds just Config.wallpaper.depth.apps, and
// never under a fullscreen window; otherwise it holds its frame and costs
// nothing. Loaded by WallpaperWindow through a Loader, so a system without
// qt6-multimedia only loses this piece (the picker says what to install).
//
// The Loader (its parent) passes: held (a change is under way), shown (the
// wallpaper on screen), screenInfo (this screen).
Item {
    id: layer

    readonly property Item host: parent
    readonly property string video: Wallpaper.brook && Wallpaper.isVideo(host?.shown ?? "") ? host.shown : ""
    readonly property bool calm: Depth.calm(Hyprland.monitorFor(host?.screenInfo ?? null))
    readonly property bool run: layer.video !== "" && !(host?.held ?? true) && layer.calm

    // hidden while a change is under way: the transition runs on the posters
    visible: layer.video !== "" && !(host?.held ?? true)

    function apply() {
        if (!player.source.toString())
            return;
        if (layer.run)
            player.play();
        else
            player.pause(); // holds (or shows) a frame
    }

    onRunChanged: layer.apply()

    MediaPlayer {
        id: player
        source: layer.video ? Wallpaper.url(layer.video) : ""
        loops: MediaPlayer.Infinite
        videoOutput: out
        onSourceChanged: layer.apply()
        onMediaStatusChanged: {
            if (mediaStatus === MediaPlayer.LoadedMedia)
                layer.apply();
        }
    }

    VideoOutput {
        id: out
        anchors.fill: parent
        fillMode: VideoOutput.PreserveAspectCrop
    }
}
