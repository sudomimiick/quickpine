import QtQuick
import Quickshell
import qs.common
import qs.services

// Acorn, the screenshot editor: a normal window (Hyprland floats and centres
// it, see hypr/quickshell.lua). It only exists while it's open.
//
//   tools   C crop · A arrow · L line · R box · E circle · P pen · M highlighter
//           T text · N numbered step · B blur · X pixelate
//   1 2 3   thin · medium · thick     Shift  straight lines, squares, circles
//   Ctrl+Z / Ctrl+Shift+Z  undo / redo
//   Ctrl+C copy · Ctrl+S save · Enter copy and close · Esc close
Scope {
    LazyLoader {
        active: Acorn.shown

        FloatingWindow {
            title: "Acorn — " + Acorn.file.split("/").pop()
            color: Theme.colors.frame
            implicitWidth: 1280
            implicitHeight: 800
            minimumSize: Qt.size(720, 460)

            onClosed: Acorn.close()

            Editor {
                anchors.fill: parent
            }
        }
    }
}
