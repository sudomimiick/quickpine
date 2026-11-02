import QtQuick
import qs.common

// A rounded text field (Adwaita's entry). `edited` fires on Enter or leaving it.
Rectangle {
    id: field

    property string text: ""
    property string placeholder: ""
    property alias input: input
    signal edited(string text)
    signal typed(string text)
    signal accepted

    // a new value from outside (undo, reset) replaces what's typed
    onTextChanged: input.text = field.text

    implicitWidth: Adw.clamp / 2
    implicitHeight: Adw.rowH - Adw.pad * 1.2
    radius: Adw.small
    color: Adw.field
    border.width: input.activeFocus ? 2 : 0
    border.color: Theme.alpha(Adw.accent, 0.7)

    TextInput {
        id: input
        anchors.fill: parent
        anchors.leftMargin: Adw.pad * 0.8
        anchors.rightMargin: Adw.pad * 0.8
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        text: field.text
        color: Adw.text
        selectionColor: Theme.alpha(Adw.accent, 0.4)
        selectedTextColor: Adw.text
        font.family: Adw.font
        font.pixelSize: Adw.body
        selectByMouse: true
        onEditingFinished: field.edited(input.text)
        onTextEdited: field.typed(input.text)
        onAccepted: field.accepted()
    }

    GText {
        anchors.fill: input
        verticalAlignment: Text.AlignVCenter
        visible: input.text === "" && !input.activeFocus
        text: field.placeholder
        color: Adw.faint
    }
}
