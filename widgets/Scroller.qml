import QtQuick
import qs.common

// Put inside a Flickable or ListView: the wheel moves it briskly (a fixed step
// per notch, eased; a touchpad swipe goes twice as far as your fingers), and a
// thin line on the right shows where you are whenever there's more than fits.
// How far both go: Grove → General → Scroll speed (Config.general.scrollSpeed).
//   Flickable { id: list … Scroller { view: list } }
// Clicks and drags go straight through to what's inside.
MouseArea {
    id: root

    required property Flickable view
    readonly property real speed: Config.general.scrollSpeed
    property real step: Theme.rem(6) * root.speed     // per mouse-wheel notch
    property real swipe: 2 * root.speed               // touchpad: × the distance your fingers moved
    property color color: Theme.colors.subtext

    readonly property real minY: root.view.originY - root.view.topMargin
    readonly property real maxY: Math.max(root.minY, root.view.originY + root.view.contentHeight + root.view.bottomMargin - root.view.height)
    readonly property bool scrollable: root.maxY > root.minY + 1

    function clamp(v) {
        return Math.max(root.minY, Math.min(root.maxY, v));
    }

    parent: root.view
    anchors.fill: parent
    z: 10
    acceptedButtons: Qt.NoButton

    onWheel: wheel => {
        if (!root.scrollable) {
            wheel.accepted = false;
            return;
        }
        wheel.accepted = true;
        root.view.cancelFlick();
        if (wheel.pixelDelta.y !== 0) {
            ease.stop();
            root.view.contentY = root.clamp(root.view.contentY - wheel.pixelDelta.y * root.swipe);
        } else {
            const from = ease.running ? ease.to : root.view.contentY;
            ease.to = root.clamp(from - wheel.angleDelta.y / 120 * root.step);
            ease.restart();
        }
        awake.restart();
    }

    NumberAnimation {
        id: ease
        target: root.view
        property: "contentY"
        duration: Theme.ms(180)
        easing.type: Easing.OutCubic
    }

    // a moment after scrolling, the line settles back to faint
    Timer {
        id: awake
        interval: 700
    }

    Rectangle {
        readonly property real span: root.view.height
        visible: root.scrollable
        x: root.width - width - Theme.rem(0.15)
        width: Theme.rem(0.22)
        height: Math.max(Theme.rem(1.6), span * span / (root.maxY - root.minY + span))
        y: (root.view.contentY - root.minY) / Math.max(1, root.maxY - root.minY) * (span - height)
        radius: width / 2
        color: root.color
        opacity: awake.running || root.view.moving ? 0.7 : 0.3

        Behavior on opacity {
            NumberAnimation { duration: Theme.anim.fast }
        }
    }
}
