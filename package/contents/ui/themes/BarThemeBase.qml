import QtQuick
import QtQuick.Window

// Shared base for all themes. Holds the common inputs every theme reads
// (geometry, colours, gradient mode, the latest bar values) plus the math
// helpers used to lay out evenly spaced, pixel-snapped bars.
Item {
    id: theme

    // ===== Inputs =====
    property int n: 32
    property int gap: 1
    property int barRadius: 0
    property color barColor: "#3daee9"
    property color gradientTopColor: "#ff5555"
    property int gradientDirection: 0   // 0 = none, 1 = vertical, 2 = horizontal, 3 = center
    property var barValues: []          // length-n array of 0..1
    property real liveAlpha: 0.85

    // Peak caps: a thin marker at each bar's recent maximum. Off by
    // default; the host theme decides how to render the caps (top-only,
    // top+bottom, etc.).
    //
    // Motion is Winamp-like: when the bar pushes a cap up, the cap holds
    // still for peakHoldFrames, then falls with constant acceleration
    // (peakGravity, in bar heights per frame²). From the very top that
    // is ~0.3 s of hold and ~0.9 s of fall at ~30 frames/s.
    property bool peakCaps: false
    readonly property int peakHoldFrames: 10
    readonly property real peakGravity: 0.0025
    property var peakValues: []
    // Per-bar fall state; plain arrays, nothing binds to them.
    property var peakHold: []
    property var peakSpeed: []
    // Off: caps follow the bar colours (the gradient's accent end for a
    // vertical gradient). On: every cap uses peakCapColor.
    property bool peakCapCustomColor: false
    property color peakCapColor: "#ffffff"
    function peakCapColorAt(i) {
        if (peakCapCustomColor) return peakCapColor
        if (horizontalGradient) return barColorAt(i)
        if (centerGradient) return barColorAtSymmetric(i)
        if (verticalGradient) return gradientTopColor
        return barColor
    }

    // Segmented bar style — bars are drawn as a stack of small slabs
    // separated by gaps, like a vintage VU meter. The gradient maps
    // across the full bar area (the `area` argument), so a quiet bar
    // shows only the bottom of the gradient and a loud one climbs
    // through it.
    property bool segmented: false

    // Colour for one segment, given which bar it belongs to and the
    // segment's index from the baseline (0 = closest to the baseline)
    // along an axis of total length `area` (device pixels). Used by both
    // bar themes.
    function segmentColor(barIdx, segIdx, area) {
        if (verticalGradient) {
            const absY = area - (segIdx + 0.5) * segPx - segIdx * segGapPx
            const f = Math.max(0, Math.min(1, absY / area))
            const a = gradientTopColor, b = barColor
            return Qt.rgba(a.r + (b.r - a.r) * f,
                           a.g + (b.g - a.g) * f,
                           a.b + (b.b - a.b) * f,
                           a.a + (b.a - a.a) * f)
        }
        if (horizontalGradient) return barColorAt(barIdx)
        if (centerGradient) return barColorAtSymmetric(barIdx)
        return barColor
    }

    // ===== Derived =====
    readonly property bool verticalGradient: gradientDirection === 1
    readonly property bool horizontalGradient: gradientDirection === 2
    readonly property bool centerGradient: gradientDirection === 3

    // Lay bars out on the *device* pixel grid so every bar, gap, cap and
    // segment is a whole number of physical pixels and keeps its size as
    // it moves. Logical pixels aren't enough with fractional scaling: at
    // 1.25x a 2 px cap covers 2 or 3 device pixels depending on its y and
    // visibly thickens as it falls, and bar widths vary the same way.
    //
    // dpr must be the window's scale. Screen.devicePixelRatio is the
    // output's integer scale on Wayland (2 at 125 %), not what the panel
    // renders at.
    readonly property real dpr: {
        const w = Window.window
        if (w && w.devicePixelRatio > 0) return w.devicePixelRatio
        return Screen.devicePixelRatio > 0 ? Screen.devicePixelRatio : 1
    }

    // Our own origin can sit between device pixels (e.g. below a title
    // whose height is fractional). originXPx/originYPx move the grid to
    // the nearest device-pixel line, up to half a pixel either way, so
    // the grid keeps its full size instead of losing a pixel to the
    // shift (which would shrink every bar slot by one).
    property real originXPx: 0
    property real originYPx: 0
    function nearestLine(scenePos) {
        const f = scenePos * dpr - Math.floor(scenePos * dpr)
        return f < 0.5 ? -f : 1 - f
    }
    function updateOrigin() {
        const p = mapToItem(null, 0, 0)
        originXPx = nearestLine(p.x)
        originYPx = nearestLine(p.y)
    }
    Component.onCompleted: updateOrigin()
    onWidthChanged: updateOrigin()
    onHeightChanged: updateOrigin()
    onDprChanged: updateOrigin()

    // A bar slot is one bar plus the gap after it; the last bar has no
    // gap after it, so n slots fill widthPx + gapPx. Whatever is left
    // over is split evenly as side margin (none when the host sized us
    // to whole slots, as main.qml does). Rounded, so a width that is
    // exact in device pixels doesn't floor one pixel short.
    readonly property int widthPx: Math.round(width * dpr)
    readonly property int gapPx: gap > 0 ? Math.max(1, Math.round(gap * dpr)) : 0
    readonly property int slotPx: n > 0 ? Math.floor((widthPx + gapPx) / n) : 0
    readonly property int barPx: Math.max(1, slotPx - gapPx)
    readonly property int offsetPx: Math.max(0, Math.floor((widthPx - (slotPx * n - gapPx)) / 2))
    function slotX(i) { return (originXPx + offsetPx + i * slotPx) / dpr }
    function barW(i) { return barPx / dpr }

    // Vertical sizes are whole device pixels too. Themes convert at the
    // end: px() for a size (or an offset inside an already aligned item),
    // py() for a y position in this item.
    readonly property int heightPx: Math.round(height * dpr)
    function px(devicePixels) { return devicePixels / dpr }
    function py(devicePixels) { return (originYPx + devicePixels) / dpr }
    readonly property int capPx: Math.max(1, Math.round(dpr))          // ~1 logical px
    readonly property int segPx: Math.max(1, Math.round(3 * dpr))
    readonly property int segGapPx: Math.max(1, Math.round(dpr))
    function barValue(i) {
        return Math.min(1, Math.max(0, barValues[i] || 0))
    }
    function peakValue(i) {
        return Math.min(1, Math.max(0, peakValues[i] || 0))
    }

    // Advance the peaks whenever a new frame arrives. barValues updates
    // at ~30 Hz both during live audio and the idle sine animation, so
    // the hold and fall are counted in those frames.
    onBarValuesChanged: {
        if (!peakCaps) return
        const fresh = peakValues.length !== n
        const arr = fresh ? new Array(n).fill(0) : peakValues.slice()
        if (fresh) {
            peakHold = new Array(n).fill(0)
            peakSpeed = new Array(n).fill(0)
        }
        for (let i = 0; i < n; i++) {
            const v = Math.min(1, Math.max(0, barValues[i] || 0))
            if (v >= arr[i]) {
                // Pushed up (or caught while falling): restart the hold.
                arr[i] = v
                peakHold[i] = peakHoldFrames
                peakSpeed[i] = 0
            } else if (peakHold[i] > 0) {
                peakHold[i]--
            } else {
                peakSpeed[i] += peakGravity
                arr[i] = Math.max(v, arr[i] - peakSpeed[i])
            }
        }
        peakValues = arr
    }
    onPeakCapsChanged: if (!peakCaps) peakValues = []

    // Per-bar solid colour for the horizontal-gradient case. Rectangle's
    // built-in gradient is always vertical, so to fade colours left→right
    // we paint each bar a single colour interpolated by its index.
    function barColorAt(i) {
        const t = n > 1 ? i / (n - 1) : 0
        const a = barColor, b = gradientTopColor
        return Qt.rgba(a.r + (b.r - a.r) * t,
                       a.g + (b.g - a.g) * t,
                       a.b + (b.b - a.b) * t,
                       a.a + (b.a - a.a) * t)
    }

    // Per-bar colour for the center-gradient case: barColor at the
    // middle index, fading to gradientTopColor at the left/right edges.
    function barColorAtSymmetric(i) {
        const cent = (n - 1) / 2
        const t = cent > 0 ? Math.abs(i - cent) / cent : 0
        const a = barColor, b = gradientTopColor
        return Qt.rgba(a.r + (b.r - a.r) * t,
                       a.g + (b.g - a.g) * t,
                       a.b + (b.b - a.b) * t,
                       a.a + (b.a - a.a) * t)
    }
}
