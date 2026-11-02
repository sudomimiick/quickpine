pragma Singleton

import QtQuick
import Quickshell
import qs.common

// Grove's look: GNOME's (libadwaita) layout and proportions, in Pinecone's
// colours. Sizes follow Adwaita's (a row is about 50 px, lists are 12 px
// round, pages are at most about 600 px wide) through Theme.rem, so they
// scale with the shell.
Singleton {
    id: root

    // the system's own sans-serif, as GNOME apps use (the shell's mono stays for glyphs)
    readonly property string font: Qt.application.font.family

    // GNOME's own light and dark greys, tinted a little towards Pinecone's
    readonly property bool light: Theme.light
    readonly property color window: root.light ? "#fafafb" : "#121216"
    readonly property color sidebar: root.light ? "#ebebed" : "#18181d"
    readonly property color card: root.light ? "#ffffff" : "#1e1e24"
    readonly property color cardHover: root.light ? "#f3f3f5" : "#25252c"
    readonly property color line: root.light ? "#14000000" : "#14ffffff"
    readonly property color selected: root.light ? "#1a000000" : "#1fffffff"
    readonly property color hover: root.light ? "#0d000000" : "#0fffffff"
    readonly property color field: root.light ? "#ebebee" : "#2a2a31"
    readonly property color track: root.light ? "#d4d4da" : "#3a3a43"           // switch and slider tracks, on a list
    readonly property color button: root.light ? "#e6e6ea" : "#2f2f36"
    readonly property color buttonHover: root.light ? "#dadadf" : "#3a3a42"
    readonly property color popover: root.light ? "#ffffff" : "#2a2a31"
    readonly property color popoverHover: root.light ? "#ececef" : "#3a3a42"
    readonly property color toggleOn: root.light ? "#ffffff" : "#45454e"        // the chosen one in a toggle group
    readonly property color text: Theme.colors.text
    readonly property color dim: Theme.colors.subtext
    readonly property color faint: Theme.colors.faint
    readonly property color accent: Theme.colors.accent
    readonly property color destructive: Theme.colors.critical

    readonly property int rowH: Theme.rem(3.85)        // ~50 px
    readonly property int pad: Theme.rem(0.95)         // ~12 px
    readonly property int radius: Theme.rem(0.92)      // ~12 px
    readonly property int small: Theme.rem(0.5)        // ~6 px: buttons, sidebar rows
    readonly property int gap: Theme.rem(1.85)         // ~24 px between groups
    readonly property int clamp: Theme.rem(46)         // ~600 px
    readonly property int sidebarW: Theme.rem(17.5)
    readonly property int header: Theme.rem(3.55)      // ~46 px

    readonly property int body: Theme.rem(1.1)         // ~14 px
    readonly property int caption: Theme.rem(0.98)     // ~13 px
    readonly property int heading: Theme.rem(1.08)
    readonly property int icon: Theme.rem(1.25)
}
