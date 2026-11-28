import QtQuick
import Qt5Compat.GraphicalEffects

// Theme 0: bars grow upward from the baseline. Optionally a blurred
// mirror image is rendered below — when reflection is on, the bars
// retract to leave room for it.
BarThemeBase {
    id: t

    // Reflection toggle and its tuning knobs.
    property bool reflection: false
    property int reflectionRatio: 25   // % of height taken by reflection
    property int blurRadius: 6

    readonly property real reflFraction: t.reflection
        ? Math.max(5, Math.min(60, reflectionRatio)) / 100.0
        : 0
    // Upright band: its height in device pixels, and the logical y where
    // it ends (the reflection starts there).
    readonly property int topHPx: Math.max(1, Math.round(t.heightPx * (1 - reflFraction)))
    readonly property real topH: t.py(topHPx)
    readonly property real reflH: Math.max(0, t.height - topH)

    Gradient {
        id: barGradient
        GradientStop { position: 0.0; color: t.gradientTopColor }
        GradientStop { position: 1.0; color: t.barColor }
    }
    // Reflection gradient (with-gradient option): top of reflection
    // continues from the bottom of the upright bar, fading to the
    // accent colour at full transparency at the far edge.
    Gradient {
        id: reflGradient
        GradientStop { position: 0.0; color: t.barColor }
        GradientStop {
            position: 1.0
            color: Qt.rgba(t.gradientTopColor.r,
                           t.gradientTopColor.g,
                           t.gradientTopColor.b, 0)
        }
    }
    // Reflection gradient (plain): same colour, fading to transparent.
    Gradient {
        id: reflGradientPlain
        GradientStop { position: 0.0; color: t.barColor }
        GradientStop {
            position: 1.0
            color: Qt.rgba(t.barColor.r, t.barColor.g, t.barColor.b, 0)
        }
    }

    // Upright bars. With reflection off, topH equals the full height
    // and they grow from the very bottom; with reflection on, they
    // grow from the split line, leaving the reflection band below.
    Repeater {
        model: t.segmented ? 0 : t.n
        delegate: Rectangle {
            readonly property int hPx: Math.max(1, Math.round(t.barValue(index) * t.topHPx))
            x: t.slotX(index)
            width: t.barW(index)
            height: t.px(hPx)
            y: t.py(t.topHPx - hPx)
            antialiasing: t.barRadius > 0
            topLeftRadius: t.barRadius
            topRightRadius: t.barRadius
            opacity: t.liveAlpha
            color: t.verticalGradient
                ? "transparent"
                : (t.horizontalGradient
                    ? t.barColorAt(index)
                    : (t.centerGradient
                        ? t.barColorAtSymmetric(index)
                        : t.barColor))
            gradient: t.verticalGradient ? barGradient : null
        }
    }

    // Segmented upright bars — a stack of slabs growing from the
    // baseline. Inner Repeater sizes its model by the bar height.
    Repeater {
        model: t.segmented ? t.n : 0
        delegate: Item {
            id: bar
            readonly property int barIdx: index
            readonly property int hPx: Math.max(1, Math.round(t.barValue(barIdx) * t.topHPx))
            x: t.slotX(barIdx)
            width: t.barW(barIdx)
            height: t.px(hPx)
            y: t.py(t.topHPx - hPx)
            opacity: t.liveAlpha

            Repeater {
                model: Math.max(1, Math.floor((bar.hPx + t.segGapPx) / (t.segPx + t.segGapPx)))
                delegate: Rectangle {
                    readonly property int segIdx: index
                    x: 0
                    y: t.px(bar.hPx - (segIdx + 1) * t.segPx - segIdx * t.segGapPx)
                    width: bar.width
                    height: t.px(t.segPx)
                    antialiasing: false
                    color: t.segmentColor(bar.barIdx, segIdx, t.topHPx)
                }
            }
        }
    }

    // Peak caps — a thin marker at each bar's recent maximum, Winamp
    // style: it marks the peak's own top row, so while the bar is at
    // its peak the cap sits on the bar (covering its top row) with no
    // gap, and it stays behind as the bar drops. Sits in the upright
    // band so it never drifts into the reflection area below. Size and
    // position are whole device pixels, so it keeps its thickness while
    // it falls.
    Repeater {
        model: t.peakCaps ? t.n : 0
        delegate: Rectangle {
            readonly property int peakPx: Math.max(1, Math.round(t.peakValue(index) * t.topHPx))
            readonly property int barPx: Math.max(1, Math.round(t.barValue(index) * t.topHPx))
            x: t.slotX(index)
            width: t.barW(index)
            height: t.px(t.capPx)
            y: t.py(Math.max(0, t.topHPx - Math.max(peakPx, barPx)))
            antialiasing: false
            opacity: t.liveAlpha
            color: t.peakCapColorAt(index)
        }
    }

    // Reflection layer — only present when enabled. Wrapped in a
    // layered Item so FastBlur softens the edges.
    Item {
        id: reflectionLayer
        visible: t.reflection
        anchors.left: parent.left
        anchors.right: parent.right
        y: t.topH
        height: t.reflH

        layer.enabled: true
        layer.smooth: true
        layer.effect: FastBlur { radius: t.blurRadius }

        Repeater {
            model: t.reflection ? t.n : 0
            delegate: Rectangle {
                id: reflBar
                readonly property real value: t.barValue(index)
                readonly property color tint: t.centerGradient
                    ? t.barColorAtSymmetric(index)
                    : t.barColorAt(index)
                x: t.slotX(index)
                width: t.barW(index)
                // Always span the full reflection band so the
                // gradient's transparent end lines up with the
                // panel edge. The audio level is conveyed via
                // opacity instead.
                height: t.reflH
                y: 0
                antialiasing: false
                opacity: t.liveAlpha * 0.85 * Math.max(0.15, value)
                color: "transparent"
                // Reflection always uses a vertical fade-to-transparent
                // — that's what makes it read as a reflection. With
                // horizontal/center gradient mode we start from the
                // per-bar tint instead of the shared base colour.
                Gradient {
                    id: tintedReflGradient
                    GradientStop { position: 0.0; color: reflBar.tint }
                    GradientStop {
                        position: 1.0
                        color: Qt.rgba(reflBar.tint.r,
                                       reflBar.tint.g,
                                       reflBar.tint.b, 0)
                    }
                }
                gradient: (t.horizontalGradient || t.centerGradient)
                    ? tintedReflGradient
                    : (t.gradientDirection !== 0 ? reflGradient : reflGradientPlain)
            }
        }
    }
}
