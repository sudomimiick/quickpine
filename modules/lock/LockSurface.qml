import QtQuick
import QtQuick.Effects
import qs.common
import qs.services
import qs.widgets

// What one screen shows while locked: the wallpaper, blurred and dimmed; the
// time and date; and a small pill to type the password in. Enter checks it,
// Esc clears it. A wrong one shakes the pill.
Item {
    id: lockView

    // the wallpaper as a picture (a video's first frame), small: it's blurred anyway
    Image {
        id: wall
        anchors.fill: parent
        visible: false
        source: Wallpaper.url(Wallpaper.picture(Wallpaper.current))
        sourceSize.width: Math.max(320, Math.round(lockView.width / 4))
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }

    MultiEffect {
        anchors.fill: parent
        source: wall
        visible: wall.status === Image.Ready
        blurEnabled: true
        blur: 1.0
        blurMax: 48
        brightness: -0.18
        saturation: -0.15
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.alpha("#000000", 0.38)
    }

    // everything fades in, so locking feels like the lights dimming
    Item {
        id: content
        anchors.fill: parent
        opacity: 0
        Component.onCompleted: fade.start()

        NumberAnimation {
            id: fade
            target: content
            property: "opacity"
            to: 1
            duration: Theme.anim.slow
            easing.type: Easing.OutCubic
        }

        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.round(parent.height * 0.24)
            spacing: Theme.rem(0.4)

            StyledText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatDateTime(Time.date, Config.bar.timeFormat)
                color: "#f4f4f8"
                font.pixelSize: Theme.rem(5.2)
                font.weight: Font.Light
            }
            StyledText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatDateTime(Time.date, "dddd, d MMMM")
                color: Theme.alpha("#f4f4f8", 0.75)
                font.pixelSize: Theme.rem(1.3)
            }
        }

        // the password pill
        Rectangle {
            id: pill
            property real shake: 0
            x: Math.round((parent.width - width) / 2 + pill.shake)
            y: Math.round(parent.height * 0.56)
            width: Theme.rem(21)
            height: Theme.rem(3.2)
            radius: height / 2
            color: Theme.alpha("#16161b", 0.6)
            border.width: 1
            border.color: Lock.state === "wrong" || Lock.state === "error" ? Theme.alpha(Theme.colors.critical, 0.7)
                : field.activeFocus ? Theme.alpha("#ffffff", 0.22) : Theme.alpha("#ffffff", 0.1)

            StyledText {
                id: glyph
                x: Theme.rem(1.1)
                anchors.verticalCenter: parent.verticalCenter
                text: Lock.state === "checking" ? "󰔟" : "󰌾"
                color: Theme.alpha("#f4f4f8", 0.7)
                font.pixelSize: Theme.rem(1.2)
            }

            TextInput {
                id: field
                anchors.left: glyph.right
                anchors.leftMargin: Theme.rem(0.8)
                anchors.right: parent.right
                anchors.rightMargin: Theme.rem(1.4)
                anchors.verticalCenter: parent.verticalCenter
                focus: true
                clip: true
                echoMode: TextInput.Password
                passwordCharacter: "●"
                readOnly: Lock.state === "checking"
                color: "#f4f4f8"
                font.family: Theme.font.family
                font.pixelSize: Theme.rem(1.1)
                font.letterSpacing: Theme.rem(0.15)
                onTextEdited: {
                    Lock.password = field.text;
                    if (Lock.state === "wrong" || Lock.state === "error")
                        Lock.state = "";
                }
                Keys.onReturnPressed: Lock.submit()
                Keys.onEnterPressed: Lock.submit()
                Keys.onEscapePressed: Lock.clear()
                Component.onCompleted: field.forceActiveFocus()
            }

            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: field.left
                visible: field.text === ""
                text: Lock.state === "checking" ? "Checking…" : "Password"
                color: Theme.alpha("#f4f4f8", 0.45)
                font.pixelSize: Theme.rem(1.05)
            }

            SequentialAnimation {
                id: shakeAnim
                NumberAnimation { target: pill; property: "shake"; to: -Theme.rem(0.9); duration: 60 }
                NumberAnimation { target: pill; property: "shake"; to: Theme.rem(0.8); duration: 80 }
                NumberAnimation { target: pill; property: "shake"; to: -Theme.rem(0.5); duration: 70 }
                NumberAnimation { target: pill; property: "shake"; to: 0; duration: 60 }
            }
        }

        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: pill.bottom
            anchors.topMargin: Theme.rem(0.9)
            text: Lock.state === "wrong" ? "Wrong password" : Lock.state === "error" ? (Lock.message || "Something went wrong") : Lock.message
            color: Lock.state ? Theme.colors.critical : Theme.alpha("#f4f4f8", 0.6)
            font.pixelSize: Theme.rem(0.95)
        }
    }

    // a click anywhere puts the keys back in the field
    MouseArea {
        anchors.fill: parent
        z: -1
        onClicked: field.forceActiveFocus()
    }

    Connections {
        target: Lock
        // cleared from outside (wrong password, Esc): empty the field too
        function onPasswordChanged() {
            if (field.text !== Lock.password)
                field.text = Lock.password;
        }
        function onShakesChanged() {
            shakeAnim.restart();
        }
    }
}
