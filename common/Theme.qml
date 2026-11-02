pragma Singleton

import QtQuick
import Quickshell

// Sizes, colours, fonts and motion for the whole shell.
// Rule: widgets never use raw pixel numbers — only Theme.rem(…) or a token below.
Singleton {
    id: root

    // ── size ─────────────────────────────────────────────────────────────────

    // 1rem in design px (a 13 px font). Every size in the shell is a multiple of it.
    readonly property real basePx: 13
    // Scaling.factor is the smart per-screen correction (see Scaling.qml).
    readonly property real remPx: basePx * Scaling.factor

    // rem(1.5) → 1.5rem, rounded to whole pixels so edges stay crisp.
    function rem(n) {
        return Math.round(n * remPx);
    }

    // Same colour, different opacity: Theme.alpha(Theme.colors.text, 0.2)
    function alpha(c, a) {
        return Qt.rgba(c.r, c.g, c.b, a);
    }

    readonly property QtObject space: QtObject {
        readonly property int xs: root.rem(0.25)
        readonly property int sm: root.rem(0.5)
        readonly property int md: root.rem(0.75)
        readonly property int lg: root.rem(1)
        readonly property int xl: root.rem(1.5)
    }

    readonly property QtObject radius: QtObject {
        readonly property int sm: root.rem(0.4)
        readonly property int md: root.rem(0.65)  // ~8px
        readonly property int lg: root.rem(1.1)
    }

    readonly property QtObject font: QtObject {
        readonly property string family: "JetBrainsMono Nerd Font Propo"
        readonly property int xs: root.rem(0.8)
        readonly property int sm: root.rem(0.9)
        readonly property int md: root.rem(1)
        readonly property int lg: root.rem(1.15)
        readonly property int xl: root.rem(1.4)
    }

    // Grove → General → Animations: Config.general.animations stretches or
    // shrinks every UI animation (1 = as designed, 0 = off).
    function ms(v) {
        return Math.max(1, Math.round(v * root.anim.k));
    }

    readonly property QtObject anim: QtObject {
        readonly property real k: Config.general.animations
        readonly property int fast: root.ms(150)
        readonly property int normal: root.ms(260)
        readonly property int slow: root.ms(420)
        // Material 3 motion curves, for Easing.BezierSpline:
        // things arriving (decelerate hard, settle softly) …
        readonly property var enter: [0.05, 0.7, 0.1, 1, 1, 1]
        // … things leaving (accelerate away) …
        readonly property var exit: [0.3, 0, 0.8, 0.15, 1, 1]
        // … and things changing shape in place.
        readonly property var move: [0.2, 0, 0, 1, 1, 1]
    }

    // Sizes for the bar and everything that hangs from it (panels, power menu).
    // One knob makes them all bigger or smaller: Config.bar.scale.
    readonly property QtObject ui: QtObject {
        readonly property real k: Config.bar.scale
        readonly property int icon: root.rem(1.15 * k)    // every glyph on the bar, one size
        readonly property int cell: root.rem(1.7 * k)     // …each centred in a square this big
        readonly property int logo: root.rem(1.35 * k)    // the launcher button
        readonly property int text: root.rem(0.92 * k)    // bar text, panel body text
        readonly property int small: root.rem(0.82 * k)   // secondary lines
        readonly property int tiny: root.rem(0.74 * k)    // keycaps, counts, hints
        readonly property int title: root.rem(1.0 * k)    // panel headings
    }

    // ── colour ──────────────────────────────────────────────────────────────
    // Near-black and greys, with a few soft, low-saturation colours used
    // sparingly: lavender for "selected / active", and blue, green, amber and
    // rose for state. Hex with alpha is #AARRGGBB.

    // With a moving wallpaper (Canopy, Brook), the bar, its panels, the
    // power menu, the pop-up and the launcher let it show through. The wallpaper
    // service sets `glass`; `fill` eases from solid (1) to Config.wallpaper.glass.
    property bool glass: false
    property real glassT: 0
    readonly property real fill: 1 - (1 - Config.wallpaper.glass) * glassT

    NumberAnimation {
        id: glassFade
        target: root
        property: "glassT"
        duration: root.anim.slow
        easing.type: Easing.InOutQuad
    }
    onGlassChanged: {
        glassFade.to = root.glass ? 1 : 0;
        glassFade.restart();
    }

    // Dark or light: set by the Appearance service (Config.appearance.style).
    property bool light: false

    readonly property QtObject colors: QtObject {
        //                                            light        dark
        readonly property color frame: root.light ? "#f3f3f6" : "#0d0d10"       // the bar and everything that grows out of it
        readonly property color frameFill: root.alpha(frame, Config.wallpaper.glassBar ? root.fill : 1)  // …as drawn (see-through with Canopy and Brook)
        readonly property color base: root.light ? "#f2f7f7fa" : "#f20f0f12"    // floating glass: popups, launcher, screenshot chips
        readonly property color launcherFill: root.alpha(base, base.a * (Config.wallpaper.glassLauncher ? root.fill : 1)) // the launcher's box, as drawn
        readonly property color surface: root.light ? "#e9e9ee" : "#16161a"     // cards inside panels
        readonly property color raised: root.light ? "#dcdce3" : "#202026"      // hover, chips, slider tracks
        readonly property color overlay: root.light ? "#f2ececf1" : "#f216161a" // small floating bits (countdown pill, tooltips)
        readonly property color border: root.light ? "#1a000000" : "#12ffffff"  // hairline

        readonly property color text: root.light ? "#1c1c22" : "#ececf0"
        readonly property color subtext: root.light ? "#5b5b67" : "#9b9ba6"
        readonly property color faint: root.light ? "#9a9aa5" : "#56565f"
        readonly property color ink: root.light ? "#ffffff" : "#121218"         // text on an accent fill

        readonly property color accent: root.light ? "#6c5cb5" : "#b4a7e0"      // lavender: selection, active workspace, today, switches
        readonly property color blue: root.light ? "#3c6cb0" : "#92acd6"        // connected things: Wi-Fi, Bluetooth
        readonly property color green: root.light ? "#3d8752" : "#9dc6a7"       // good news: a VPN that is on
        readonly property color warn: root.light ? "#a3700c" : "#dcb87f"        // amber: battery low, urgent workspace
        readonly property color critical: root.light ? "#bf4545" : "#e08f8f"    // rose: critical notification, battery very low, shut down
    }
}
