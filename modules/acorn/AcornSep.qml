import QtQuick
import qs.common

// a thin divider between groups on Acorn's bars: upright in a row,
// across in a column
Rectangle {
    property bool across: false

    x: across && parent ? (parent.width - width) / 2 : 0
    y: !across && parent ? (parent.height - height) / 2 : 0
    width: across ? Theme.rem(1.8) : 1
    height: across ? 1 : Theme.rem(1.6)
    color: Theme.colors.border
}
