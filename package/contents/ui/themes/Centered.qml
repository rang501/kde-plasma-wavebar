import QtQuick

// Theme 2: bars centred vertically, extending equally up and down.
BarThemeBase {
    id: t

    // Centred-theme gradient: accent at both ends, base in the middle,
    // so the bar looks symmetric around the centreline.
    Gradient {
        id: centeredGradient
        GradientStop { position: 0.0; color: t.gradientTopColor }
        GradientStop { position: 0.5; color: t.barColor }
        GradientStop { position: 1.0; color: t.gradientTopColor }
    }

    // Everything is laid out in whole device pixels around one centreline
    // (see BarThemeBase), so both halves and both caps stay symmetric.
    readonly property int centerPx: Math.floor(t.heightPx / 2)
    function halfPx(v) { return Math.max(1, Math.round(v * t.heightPx / 2)) }

    Repeater {
        model: t.segmented ? 0 : t.n
        delegate: Rectangle {
            readonly property int halfH: t.halfPx(t.barValue(index))
            x: t.slotX(index)
            width: t.barW(index)
            height: t.px(2 * halfH)
            y: t.py(t.centerPx - halfH)
            antialiasing: t.barRadius > 0
            radius: t.barRadius
            opacity: t.liveAlpha
            color: t.verticalGradient
                ? "transparent"
                : (t.horizontalGradient
                    ? t.barColorAt(index)
                    : (t.centerGradient
                        ? t.barColorAtSymmetric(index)
                        : t.barColor))
            gradient: t.verticalGradient ? centeredGradient : null
        }
    }

    // Segmented bars — slabs grow outward from the centreline. We
    // render top half and bottom half independently so the segment
    // grid aligns with both edges instead of one.
    Repeater {
        model: t.segmented ? t.n : 0
        delegate: Item {
            id: bar
            readonly property int barIdx: index
            readonly property int halfH: t.halfPx(t.barValue(barIdx))
            x: t.slotX(barIdx)
            width: t.barW(barIdx)
            y: 0
            height: t.height
            opacity: t.liveAlpha

            // Top half: segments stack upward from just above the centre.
            Repeater {
                model: Math.max(1, Math.floor((bar.halfH + t.segGapPx) / (t.segPx + t.segGapPx)))
                delegate: Rectangle {
                    readonly property int segIdx: index
                    x: 0
                    y: t.py(t.centerPx - (segIdx + 1) * t.segPx - segIdx * t.segGapPx)
                    width: bar.width
                    height: t.px(t.segPx)
                    antialiasing: false
                    color: t.segmentColor(bar.barIdx, segIdx, t.centerPx)
                }
            }
            // Bottom half: mirror — same segment indexing for matching colour.
            Repeater {
                model: Math.max(1, Math.floor((bar.halfH + t.segGapPx) / (t.segPx + t.segGapPx)))
                delegate: Rectangle {
                    readonly property int segIdx: index
                    x: 0
                    y: t.py(t.centerPx + segIdx * (t.segPx + t.segGapPx))
                    width: bar.width
                    height: t.px(t.segPx)
                    antialiasing: false
                    color: t.segmentColor(bar.barIdx, segIdx, t.centerPx)
                }
            }
        }
    }

    // Peak caps — top + bottom markers, since the bar grows symmetrically
    // around the centreline. Like BarsBottom, each marks the outermost
    // row of the peak, so it rests on the bar's end while the bar is at
    // its peak and stays behind as it drops.
    Repeater {
        model: t.peakCaps ? t.n : 0
        delegate: Rectangle {
            readonly property int barTop: t.centerPx - t.halfPx(t.barValue(index))
            readonly property int peakTop: t.centerPx - t.halfPx(t.peakValue(index))
            x: t.slotX(index)
            width: t.barW(index)
            height: t.px(t.capPx)
            y: t.py(Math.max(0, Math.min(peakTop, barTop)))
            antialiasing: false
            opacity: t.liveAlpha
            color: t.peakCapColorAt(index)
        }
    }
    Repeater {
        model: t.peakCaps ? t.n : 0
        delegate: Rectangle {
            readonly property int barBot: t.centerPx + t.halfPx(t.barValue(index))
            readonly property int peakBot: t.centerPx + t.halfPx(t.peakValue(index))
            x: t.slotX(index)
            width: t.barW(index)
            height: t.px(t.capPx)
            y: t.py(Math.min(t.heightPx, Math.max(peakBot, barBot)) - t.capPx)
            antialiasing: false
            opacity: t.liveAlpha
            color: t.peakCapColorAt(index)
        }
    }
}
