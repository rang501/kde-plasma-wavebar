import QtQuick
import QtQuick.Window

// One-line title that scrolls when it doesn't fit.
//
// mode 0: no scrolling, the text is cut off with "…".
// mode 1: loop — the text runs left continuously, followed by a
//         separator and the start again (marquee).
// mode 2: back and forth — scroll to the end, pause, scroll back, pause.
//
// The text moves in whole device pixels on a timer instead of an
// animation, so pixel fonts stay crisp instead of blurring between
// pixels while they move.
Item {
    id: st

    property string text: ""
    property font font
    property color color: "white"
    property int mode: 0
    property bool running: true
    property real speed: 30          // logical px per second
    property int pauseMs: 1500       // mode 2: pause at each end
    property string separator: "   ***   "

    readonly property real dpr: {
        const w = Window.window
        if (w && w.devicePixelRatio > 0) return w.devicePixelRatio
        return Screen.devicePixelRatio > 0 ? Screen.devicePixelRatio : 1
    }

    clip: true
    implicitHeight: label.implicitHeight

    TextMetrics {
        id: plain
        font: st.font
        text: st.text
    }
    readonly property bool overflowing: mode !== 0 && plain.advanceWidth > width
    readonly property bool looping: overflowing && mode === 1

    // How far the text has scrolled, in device pixels.
    property int offsetPx: 0
    property int direction: 1
    property int pauseTicks: 0
    // Loop period: one copy of text + separator, in device pixels.
    readonly property int loopPx: Math.max(1, Math.round(label.implicitWidth * dpr))
    // Back-and-forth range, in device pixels.
    readonly property int rangePx: Math.max(0, Math.ceil((plain.advanceWidth - width) * dpr))

    function restart() {
        offsetPx = 0
        direction = 1
        pauseTicks = mode === 2 ? Math.round(pauseMs / ticker.interval) : 0
    }
    onTextChanged: restart()
    onModeChanged: restart()
    onWidthChanged: restart()

    Text {
        id: label
        text: st.looping ? st.text + st.separator : st.text
        font: st.font
        color: st.color
        x: st.overflowing ? -st.offsetPx / st.dpr : 0
        width: st.overflowing ? implicitWidth : st.width
        elide: st.overflowing ? Text.ElideNone : Text.ElideRight
    }
    // Second copy that follows the first, so the loop has no gap.
    Text {
        visible: st.looping
        text: label.text
        font: st.font
        color: st.color
        x: (st.loopPx - st.offsetPx) / st.dpr
    }

    Timer {
        id: ticker
        // One device pixel per tick.
        interval: Math.max(10, Math.round(1000 / (st.speed * st.dpr)))
        repeat: true
        running: st.overflowing && st.running && st.visible
        onTriggered: {
            if (st.mode === 1) {
                st.offsetPx = (st.offsetPx + 1) % st.loopPx
                return
            }
            if (st.pauseTicks > 0) {
                st.pauseTicks--
                return
            }
            st.offsetPx += st.direction
            if (st.offsetPx >= st.rangePx || st.offsetPx <= 0) {
                st.offsetPx = Math.max(0, Math.min(st.rangePx, st.offsetPx))
                st.direction = st.offsetPx > 0 ? -1 : 1
                st.pauseTicks = Math.round(st.pauseMs / interval)
            }
        }
    }
}
