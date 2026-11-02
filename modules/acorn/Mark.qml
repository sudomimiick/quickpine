pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import QtQuick.Effects

// One mark on the picture, in the picture's own pixels:
//   { kind, color, size, x1, y1, x2, y2, points, text, n }
// kind: arrow · line · rect · ellipse · pen · marker · text · number · blur · pixelate
Item {
    id: mark

    required property var note
    required property Item picture   // the screenshot (blur and pixelate read from it)

    readonly property real bx: Math.min(note.x1, note.x2)
    readonly property real by: Math.min(note.y1, note.y2)
    readonly property real w: Math.abs(note.x2 - note.x1)
    readonly property real h: Math.abs(note.y2 - note.y1)

    // dark text on light colours, light on dark
    function onColor(c) {
        const k = Qt.color(c);
        return 0.299 * k.r + 0.587 * k.g + 0.114 * k.b > 0.6 ? "#141418" : "#ffffff";
    }

    Loader {
        sourceComponent: {
            switch (mark.note.kind) {
            case "arrow":
                return arrow;
            case "line":
                return line;
            case "rect":
                return box;
            case "ellipse":
                return oval;
            case "pen":
                return pen;
            case "marker":
                return marker;
            case "text":
                return words;
            case "number":
                return step;
            case "blur":
                return blur;
            case "pixelate":
                return pixels;
            }
            return null;
        }
    }

    Component {
        id: line
        Shape {
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: mark.note.color
                strokeWidth: mark.note.size
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                PathPolyline {
                    path: [Qt.point(mark.note.x1, mark.note.y1), Qt.point(mark.note.x2, mark.note.y2)]
                }
            }
        }
    }

    Component {
        id: arrow
        Shape {
            id: arrowShape
            preferredRendererType: Shape.CurveRenderer
            // the head: a filled triangle at (x2, y2); the shaft stops at its base
            readonly property real len: Math.hypot(mark.note.x2 - mark.note.x1, mark.note.y2 - mark.note.y1)
            readonly property real head: Math.min(mark.note.size * 4 + 8, len * 0.6)
            readonly property real ang: Math.atan2(mark.note.y2 - mark.note.y1, mark.note.x2 - mark.note.x1)
            readonly property real spread: Math.PI / 7
            readonly property point tip: Qt.point(mark.note.x2, mark.note.y2)
            readonly property point wingA: Qt.point(mark.note.x2 - head * Math.cos(ang - spread), mark.note.y2 - head * Math.sin(ang - spread))
            readonly property point wingB: Qt.point(mark.note.x2 - head * Math.cos(ang + spread), mark.note.y2 - head * Math.sin(ang + spread))
            readonly property point base: Qt.point(mark.note.x2 - head * 0.8 * Math.cos(ang), mark.note.y2 - head * 0.8 * Math.sin(ang))

            ShapePath {
                strokeColor: mark.note.color
                strokeWidth: mark.note.size
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                PathPolyline {
                    path: [Qt.point(mark.note.x1, mark.note.y1), arrowShape.base]
                }
            }
            ShapePath {
                strokeColor: mark.note.color
                strokeWidth: Math.max(1, mark.note.size * 0.5)
                fillColor: mark.note.color
                joinStyle: ShapePath.RoundJoin
                PathPolyline {
                    path: [arrowShape.tip, arrowShape.wingA, arrowShape.wingB, arrowShape.tip]
                }
            }
        }
    }

    Component {
        id: box
        Shape {
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: mark.note.color
                strokeWidth: mark.note.size
                fillColor: "transparent"
                joinStyle: ShapePath.RoundJoin
                PathPolyline {
                    path: [Qt.point(mark.bx, mark.by), Qt.point(mark.bx + mark.w, mark.by),
                        Qt.point(mark.bx + mark.w, mark.by + mark.h), Qt.point(mark.bx, mark.by + mark.h),
                        Qt.point(mark.bx, mark.by)]
                }
            }
        }
    }

    Component {
        id: oval
        Shape {
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: mark.note.color
                strokeWidth: mark.note.size
                fillColor: "transparent"
                startX: mark.bx
                startY: mark.by + mark.h / 2
                PathArc {
                    x: mark.bx + mark.w
                    y: mark.by + mark.h / 2
                    radiusX: Math.max(0.5, mark.w / 2)
                    radiusY: Math.max(0.5, mark.h / 2)
                }
                PathArc {
                    x: mark.bx
                    y: mark.by + mark.h / 2
                    radiusX: Math.max(0.5, mark.w / 2)
                    radiusY: Math.max(0.5, mark.h / 2)
                }
            }
        }
    }

    Component {
        id: pen
        Shape {
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: mark.note.color
                strokeWidth: mark.note.size
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin
                PathPolyline {
                    path: mark.note.points ?? []
                }
            }
        }
    }

    // a highlighter: wide and see-through, drawn as one layer so its own
    // overlaps don't darken
    Component {
        id: marker
        Shape {
            preferredRendererType: Shape.CurveRenderer
            opacity: 0.4
            layer.enabled: true
            ShapePath {
                strokeColor: mark.note.color
                strokeWidth: mark.note.size * 4
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin
                PathPolyline {
                    path: mark.note.points ?? []
                }
            }
        }
    }

    Component {
        id: words
        Text {
            x: mark.note.x1
            y: mark.note.y1
            text: mark.note.text ?? ""
            color: mark.note.color
            font.pixelSize: mark.note.size
            font.weight: Font.Bold
            style: Text.Outline
            styleColor: Qt.rgba(0, 0, 0, mark.onColor(mark.note.color) === "#ffffff" ? 0.0 : 0.55)
        }
    }

    // a numbered step: 1, 2, 3 … in a filled circle
    Component {
        id: step
        Rectangle {
            readonly property real d: mark.note.size
            x: mark.note.x1 - d / 2
            y: mark.note.y1 - d / 2
            width: d
            height: d
            radius: d / 2
            color: mark.note.color
            border.width: Math.max(1, d * 0.06)
            border.color: Qt.rgba(1, 1, 1, 0.85)

            Text {
                anchors.centerIn: parent
                text: String(mark.note.n)
                color: mark.onColor(mark.note.color)
                font.pixelSize: parent.d * 0.55
                font.weight: Font.Bold
            }
        }
    }

    Component {
        id: blur
        Item {
            x: mark.bx
            y: mark.by
            width: Math.max(1, mark.w)
            height: Math.max(1, mark.h)
            clip: true

            ShaderEffectSource {
                id: blurSource
                anchors.fill: parent
                sourceItem: mark.picture
                sourceRect: Qt.rect(mark.bx, mark.by, Math.max(1, mark.w), Math.max(1, mark.h))
                visible: false
            }
            MultiEffect {
                anchors.fill: parent
                source: blurSource
                autoPaddingEnabled: false
                blurEnabled: true
                blur: 1.0
                blurMax: 64
                blurMultiplier: 1.5
            }
        }
    }

    // pixelate: the region read at a fraction of its size, shown blocky
    Component {
        id: pixels
        ShaderEffectSource {
            readonly property real block: Math.max(6, mark.note.size * 3)
            x: mark.bx
            y: mark.by
            width: Math.max(1, mark.w)
            height: Math.max(1, mark.h)
            sourceItem: mark.picture
            sourceRect: Qt.rect(mark.bx, mark.by, Math.max(1, mark.w), Math.max(1, mark.h))
            textureSize: Qt.size(Math.max(1, Math.round(mark.w / block)), Math.max(1, Math.round(mark.h / block)))
            smooth: false
        }
    }
}
