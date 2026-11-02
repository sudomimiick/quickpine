pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Window
import Quickshell
import Quickshell.Widgets
import qs.common
import qs.services
import qs.widgets

// The wallpaper picker: your wallpapers on an endless strip, the chosen one in
// the middle; past the last one comes the first again.
//   ← → (h l, Tab, scroll, drag)  choose · Enter or click  set it · Esc  close
// While you browse, the picture you rest on is decoded at full size in the
// background, so setting it starts the transition straight away.
Item {
    id: picker

    readonly property real aspect: Screen.height > 0 ? Screen.width / Screen.height : 16 / 10
    readonly property int thumbH: Theme.rem(8.6 * Theme.ui.k)
    readonly property int thumbW: Math.round(thumbH * aspect)
    readonly property int gap: Theme.rem(0.7)
    readonly property int pitch: thumbW + gap         // one card and the gap after it
    readonly property int ring: Theme.rem(0.22)
    readonly property int moveMs: 220
    readonly property bool open: Drawers.current === "wallpaper"

    // The strip is a loop: the first wallpaper comes straight after the last.
    // It always holds enough cards to run past both ends (an odd number, so one
    // sits in the middle); with fewer wallpapers than that, they go round twice
    // or more, so there's never a gap and nothing jumps.
    readonly property int n: Wallpaper.files.length
    readonly property int slots: 2 * Math.ceil(strip.width / pitch / 2) + 1
    readonly property int laps: n > 1 ? Math.ceil(slots / n) : 1
    readonly property int total: n * laps
    readonly property int pick: n ? ((view.currentIndex % n) + n) % n : 0   // which wallpaper is in the middle
    readonly property string chosen: Wallpaper.files[pick] ?? ""
    property bool moved: false        // you've browsed since opening (don't jump back)
    // how Canopy's depth layers are coming along
    readonly property string depthNote: !Wallpaper.canopy ? ""
        : Depth.status === "preparing" ? ` · ${Depth.progress || "preparing"}…`
        : Depth.status ? " · couldn't add depth" : ""

    implicitWidth: Math.round(Math.min(Screen.width * 0.64, Theme.rem(78 * Theme.ui.k)))
    implicitHeight: col.implicitHeight

    function apply(i) {
        const p = Wallpaper.files[i];
        if (!p)
            return;
        Wallpaper.set(p);
        Drawers.close();
    }

    // open on the wallpaper you have now, in the middle, without rolling there
    function showCurrent() {
        if (!picker.total)
            return;
        view.highlightMoveDuration = 0;
        view.currentIndex = Math.max(0, Wallpaper.indexOf(Wallpaper.current));
        view.highlightMoveDuration = picker.moveMs;
    }

    function opened() {
        picker.moved = false;
        picker.showCurrent();
        Qt.callLater(() => view.forceActiveFocus());
    }

    // d cards along, rolling the way you pressed (round the end, too)
    function go(d) {
        if (picker.total < 2)
            return;
        picker.moved = true;
        for (let k = 0; k < Math.abs(d); k++) {
            if (d > 0)
                view.incrementCurrentIndex();
            else
                view.decrementCurrentIndex();
        }
    }

    // to wallpaper r, the shorter way round
    function goTo(r) {
        const n = picker.n;
        if (n < 2)
            return;
        let d = ((r - picker.pick) % n + n) % n;
        if (d > n / 2)
            d -= n;
        picker.go(d);
    }

    Connections {
        target: Drawers
        function onCurrentChanged() {
            if (Drawers.current === "wallpaper")
                picker.opened();
        }
    }

    // the list arrives a moment after opening the first time
    Connections {
        target: Wallpaper
        function onFilesChanged() {
            if (picker.open && !picker.moved)
                Qt.callLater(picker.showCurrent);
        }
    }

    onTotalChanged: {
        if (picker.open && !picker.moved)
            Qt.callLater(picker.showCurrent);
    }

    Component.onCompleted: {
        if (picker.open)
            picker.opened();
    }

    // decode the full-size picture of the one you rest on
    Timer {
        id: previewDelay
        interval: 180
        onTriggered: {
            if (picker.open && picker.chosen !== Wallpaper.current)
                Wallpaper.preview = picker.chosen;
        }
    }

    Column {
        id: col
        width: parent.width
        spacing: Theme.space.sm

        Heading {
            text: "Wallpapers"
            note: (picker.n ? `${picker.pick + 1} of ${picker.n}` : "") + picker.depthNote

            // the three kinds, each with its own folder:
            // Still pictures · Canopy (moves in depth) · Brook (video loops)
            Repeater {
                model: Config.wallpaper.draw ? [
                    { id: "still", text: "󰋩  Still", label: "Still pictures" },
                    { id: "canopy", text: "󰐅  Canopy", label: "Canopy: pictures that move in depth" },
                    { id: "brook", text: "󰞍  Brook", label: "Brook: video loops" }
                ] : []
                delegate: ChipButton {
                    required property var modelData
                    anchors.verticalCenter: parent.verticalCenter
                    checked: Wallpaper.mode === modelData.id
                    text: modelData.text
                    label: modelData.label
                    onClicked: Wallpaper.setMode(modelData.id)
                }
            }
            ChipButton {
                anchors.verticalCenter: parent.verticalCenter
                visible: picker.n > 1
                text: "󰒝  Random"
                onClicked: {
                    Wallpaper.random();
                    Drawers.close();
                }
            }
        }

        // ── the strip ───────────────────────────────────────────────────────
        Item {
            id: strip
            width: parent.width
            height: picker.thumbH + picker.ring * 4
            visible: picker.n > 0

            PathView {
                id: view

                anchors.fill: parent
                clip: true
                focus: true
                model: picker.total
                // cards one pitch apart along a straight line through the middle,
                // running off both ends
                pathItemCount: Math.max(1, Math.min(picker.total, picker.slots))
                path: Path {
                    startX: view.width / 2 - view.pathItemCount * picker.pitch / 2
                    startY: view.height / 2
                    PathLine {
                        x: view.width / 2 + view.pathItemCount * picker.pitch / 2
                        y: view.height / 2
                    }
                }
                // the chosen one always sits in the middle; the strip glides to it
                preferredHighlightBegin: 0.5
                preferredHighlightEnd: 0.5
                highlightRangeMode: PathView.StrictlyEnforceRange
                highlightMoveDuration: picker.moveMs
                interactive: picker.total > 1
                dragMargin: height / 2       // drag it from anywhere on the strip

                onCurrentIndexChanged: previewDelay.restart()
                onDragStarted: picker.moved = true

                Keys.onPressed: event => {
                    switch (event.key) {
                    case Qt.Key_H:
                    case Qt.Key_Backtab:
                    case Qt.Key_Left:
                        picker.go(-1);
                        break;
                    case Qt.Key_L:
                    case Qt.Key_Tab:
                    case Qt.Key_Right:
                        picker.go(1);
                        break;
                    case Qt.Key_PageUp:
                        picker.go(-5);
                        break;
                    case Qt.Key_PageDown:
                        picker.go(5);
                        break;
                    case Qt.Key_Home:
                        picker.goTo(0);
                        break;
                    case Qt.Key_End:
                        picker.goTo(picker.n - 1);
                        break;
                    case Qt.Key_Return:
                    case Qt.Key_Enter:
                    case Qt.Key_Space:
                        picker.apply(picker.pick);
                        break;
                    default:
                        return; // Esc and the rest go on to the panel
                    }
                    event.accepted = true;
                }

                delegate: Item {
                    id: card

                    required property int index
                    readonly property int wall: picker.n ? index % picker.n : 0
                    readonly property string path: Wallpaper.files[wall] ?? ""
                    readonly property bool chosen: PathView.isCurrentItem
                    readonly property bool inUse: path === Wallpaper.current
                    readonly property string thumb: Wallpaper.thumbUrl(path)
                    // cards fade out towards both ends of the strip
                    readonly property real edge: {
                        const c = x + width / 2;
                        const d = Math.min(c, view.width - c);
                        return Math.max(0, Math.min(1, (d + picker.thumbW * 0.1) / (picker.thumbW * 0.9)));
                    }

                    width: picker.thumbW
                    height: strip.height
                    scale: chosen ? 1 : 0.84
                    opacity: chosen ? 1 : 0.5

                    Behavior on scale {
                        NumberAnimation { duration: Theme.ms(220); easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.anim.move }
                    }
                    Behavior on opacity {
                        NumberAnimation { duration: Theme.ms(180) }
                    }

                    Item {
                        anchors.fill: parent
                        opacity: card.edge
                        visible: opacity > 0

                        // a lavender ring round the chosen one
                        Rectangle {
                            anchors.centerIn: parent
                            width: picker.thumbW + picker.ring * 2
                            height: picker.thumbH + picker.ring * 2
                            radius: Theme.radius.lg + picker.ring
                            color: "transparent"
                            border.width: Math.max(2, Math.round(picker.ring * 0.7))
                            border.color: Theme.colors.accent
                            opacity: card.chosen ? 1 : 0

                            Behavior on opacity {
                                NumberAnimation { duration: Theme.ms(180) }
                            }
                        }

                        ClippingRectangle {
                            anchors.centerIn: parent
                            width: picker.thumbW
                            height: picker.thumbH
                            radius: Theme.radius.lg
                            color: Theme.colors.surface

                            Image {
                                anchors.fill: parent
                                // the cached thumbnail; the picture itself only if no thumbnailer is installed
                                source: card.thumb || (Wallpaper.scanning || Wallpaper.missing[card.path] ? "" : Wallpaper.url(Wallpaper.picture(card.path)))
                                sourceSize.width: Math.round(picker.thumbW * Screen.devicePixelRatio)
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                smooth: true
                                opacity: status === Image.Ready ? 1 : 0

                                Behavior on opacity {
                                    NumberAnimation { duration: Theme.anim.fast }
                                }
                            }
                        }

                        // a video loop (Brook)
                        Rectangle {
                            visible: Wallpaper.isVideo(card.path)
                            anchors.left: parent.left
                            anchors.bottom: parent.bottom
                            anchors.leftMargin: Theme.rem(0.5)
                            anchors.bottomMargin: (parent.height - picker.thumbH) / 2 + Theme.rem(0.5)
                            width: Theme.rem(1.5)
                            height: width
                            radius: width / 2
                            color: Theme.alpha(Theme.colors.frame, 0.75)

                            StyledText {
                                anchors.centerIn: parent
                                anchors.horizontalCenterOffset: 1
                                text: "󰐊"
                                color: Theme.colors.text
                                font.pixelSize: Theme.ui.small
                            }
                        }

                        // the one you have now
                        Rectangle {
                            visible: card.inUse
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            anchors.rightMargin: Theme.rem(0.5)
                            anchors.bottomMargin: (parent.height - picker.thumbH) / 2 + Theme.rem(0.5)
                            width: Theme.rem(1.5)
                            height: width
                            radius: width / 2
                            color: Theme.colors.accent

                            StyledText {
                                anchors.centerIn: parent
                                text: "󰄬"
                                color: Theme.colors.ink
                                font.pixelSize: Theme.ui.small
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: picker.apply(card.wall)
                    }
                }
            }

            // one wallpaper per scroll notch (clicks and drags go through to the strip)
            MouseArea {
                property real wheelAcc: 0

                anchors.fill: parent
                acceptedButtons: Qt.NoButton
                onWheel: event => {
                    wheelAcc += event.angleDelta.y || -event.angleDelta.x;
                    while (wheelAcc >= 120) {
                        picker.go(-1);
                        wheelAcc -= 120;
                    }
                    while (wheelAcc <= -120) {
                        picker.go(1);
                        wheelAcc += 120;
                    }
                }
            }
        }

        // the chosen one's name, and how to drive it
        Item {
            visible: picker.n > 0
            width: parent.width
            height: Theme.rem(1.8 * Theme.ui.k)

            StyledText {
                anchors.centerIn: parent
                width: Math.min(implicitWidth, parent.width * 0.6)
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideMiddle
                text: Wallpaper.title(picker.chosen)
                font.pixelSize: Theme.ui.text
            }
            StyledText {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: "← → choose · Enter set · Esc close"
                color: Theme.colors.faint
                font.pixelSize: Theme.ui.tiny
            }
        }

        // why Canopy isn't moving
        Hint {
            visible: Wallpaper.canopy && (Depth.status === "failed" || Depth.status === "missing") && Depth.message !== ""
            text: Depth.message
        }

        // why Brook can't play
        Hint {
            visible: Wallpaper.brook && Wallpaper.brookBroken
            text: "Brook needs the video player: sudo pacman -S qt6-multimedia-ffmpeg ffmpeg, then restart the shell (qs kill; qs -d -n)."
        }

        Hint {
            visible: Wallpaper.files.length === 0
            readonly property string where: Wallpaper.listDir.replace(Wallpaper.home, "~")
            text: Wallpaper.scanning ? "Looking for wallpapers…"
                : Wallpaper.canopy
                ? `No pictures in ${where} yet. Put the ones you want to move in depth there: portraits, anime art and landscapes work best.`
                : Wallpaper.brook
                ? `No videos in ${where} yet. Put video loops there (mp4, webm, mkv, mov); they play muted.`
                : `No pictures in ${where}. Put some there, or point Config.wallpaper.directory somewhere else.`
        }
    }
}
