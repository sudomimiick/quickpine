import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.common
import qs.services

// Canopy on one screen: the picture moves in depth with the
// cursor (shaders/depth.frag). It lies over the plain picture and reads it as
// its texture, starts out looking exactly like it, then eases into motion and
// a slight zoom; when a window opens on the workspace it eases back and stops
// drawing. A wallpaper change hides it at once (the split transition runs on
// the plain pictures) and it eases back in once the new one's layers are ready.
Item {
    id: layer

    required property ShellScreen shellScreen
    required property Image picture       // the wallpaper as drawn: its decoded texture is the source
    required property string shown        // the picture on screen
    property bool held: false             // a wallpaper change is under way

    readonly property var monitor: Hyprland.monitorFor(layer.shellScreen)
    readonly property bool mine: Depth.ready && Depth.path === layer.shown
    readonly property bool loaded: layer.picture.status === Image.Ready && layersImage.status === Image.Ready
        && (!Depth.layered || backdropImage.status === Image.Ready)
    readonly property bool live: layer.mine && layer.loaded && !layer.held && Depth.calm(layer.monitor)

    // 0 = flat and still (just like the plain picture) … 1 = moving
    property real amount: 0

    // How far "motion 1" moves at the screen's edge, as a share of the screen:
    // a camera 21° from centre to top (42° field of view, as NextKde) swinging
    // round the subject by Config's angle, times this picture's range
    readonly property real tanHalf: Math.tan(Math.PI * 21 / 180)
    readonly property real kx: Math.sin(Math.PI * Config.wallpaper.depth.swing / 180)
        / (2 * layer.tanHalf * Math.max(0.1, layer.screenAspect)) * Depth.range
    readonly property real ky: Math.sin(Math.PI * Config.wallpaper.depth.swing * Config.wallpaper.depth.vertical / 180)
        / (2 * layer.tanHalf) * Depth.range
    readonly property real subjectMove: Math.max(0, Config.wallpaper.depth.subjectMove)
    // enlarged enough that nothing pulls the picture's edge into view
    readonly property real zoomTo: Math.max(Config.wallpaper.depth.zoom,
        1 + 2 * (Math.max(Math.abs(layer.kx), Math.abs(layer.ky)) + layer.subjectMove) + 0.01)
    readonly property real dir: Config.wallpaper.depth.invert ? -1 : 1

    // the picture is cropped to fill the screen; the shader needs the same crop
    readonly property real imageAspect: layer.picture.implicitWidth / Math.max(1, layer.picture.implicitHeight)
    readonly property real screenAspect: layer.width / Math.max(1, layer.height)
    readonly property vector2d crop: layer.imageAspect > layer.screenAspect
        ? Qt.vector2d(layer.screenAspect / layer.imageAspect, 1)
        : Qt.vector2d(1, layer.imageAspect / layer.screenAspect)

    // where the cursor is on this screen, -1 … 1 each way; small moves count a
    // little more than big ones (Config.wallpaper.depth.sensitivity)
    function curve(v) {
        const g = Math.max(1, Config.wallpaper.depth.sensitivity);
        const c = Math.max(-1, Math.min(1, v));
        return g === 1 ? c : Math.tanh(g * c) / Math.tanh(g);
    }
    readonly property bool centred: !layer.live || (Depth.resting && Config.wallpaper.depth.idle === "centre")
    readonly property real aimX: layer.centred ? 0
        : layer.curve((Depth.cursorX - layer.shellScreen.x) / Math.max(1, layer.shellScreen.width) * 2 - 1)
    readonly property real aimY: layer.centred ? 0
        : layer.curve((Depth.cursorY - layer.shellScreen.y) / Math.max(1, layer.shellScreen.height) * 2 - 1)

    // the picture follows the cursor softly, never jumping
    property real px: layer.aimX
    property real py: layer.aimY
    Behavior on px {
        SmoothedAnimation {
            duration: Config.wallpaper.depth.smoothing
            velocity: -1
        }
    }
    Behavior on py {
        SmoothedAnimation {
            duration: Config.wallpaper.depth.smoothing
            velocity: -1
        }
    }

    // drawing at all (the plain picture underneath is hidden meanwhile)
    readonly property bool drawing: layer.amount > 0
    opacity: layer.picture.opacity

    NumberAnimation {
        id: ease
        target: layer
        property: "amount"
        duration: 900
        easing.type: Easing.InOutCubic
    }

    onLiveChanged: {
        if (layer.held)
            return;
        ease.to = layer.live ? 1 : 0;
        ease.restart();
    }

    // a new wallpaper: gone at once, so the transition shows the plain pictures
    onHeldChanged: {
        if (layer.held) {
            ease.stop();
            layer.amount = 0;
        } else if (layer.live) {
            ease.to = 1;
            ease.restart();
        }
    }

    // The two textures. They stay "visible" as one-pixel items just off the
    // screen: Qt only refreshes a texture for items it draws, and these must be
    // fresh the moment the effect starts.
    Image {
        id: layersImage
        x: -2
        width: 1
        height: 1
        source: layer.mine ? Depth.url("layers.png") : "" // red: depth behind the near part · green: depth · blue: the near part
        asynchronous: true
        smooth: true
        cache: false
    }

    Image {
        id: backdropImage
        x: -2
        width: 1
        height: 1
        source: layer.mine && Depth.layered ? Depth.url("fill.jpg") : "" // the picture with its near part painted out
        asynchronous: true
        smooth: true
        cache: false
    }

    ShaderEffect {
        anchors.fill: parent
        visible: layer.drawing

        property variant picture: layer.picture
        property variant backdrop: Depth.layered && backdropImage.status === Image.Ready ? backdropImage : layer.picture
        property variant layers: layersImage
        property vector2d offset: Qt.vector2d(layer.dir * layer.px * layer.kx * layer.amount,
            layer.dir * layer.py * layer.ky * layer.amount)
        property vector2d travel: Qt.vector2d(-layer.dir * layer.px * layer.subjectMove * layer.amount,
            -layer.dir * layer.py * layer.subjectMove * layer.amount)
        property vector2d crop: layer.crop
        property real zoom: 1 + (layer.zoomTo - 1) * layer.amount
        property real layered: Depth.layered && backdropImage.status === Image.Ready ? 1 : 0
        property real nearest: Depth.nearest

        fragmentShader: Depth.shaderUrl
    }
}
