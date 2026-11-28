import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.plasma.plasma5support as P5Support

KCM.SimpleKCM {
    id: page

    property string selectedName: ""

    property alias cfg_device: page.selectedName
    property alias cfg_barCount: barCountSpin.value
    property alias cfg_widgetWidth: widthSpin.value
    property alias cfg_sidePadding: sidePaddingSpin.value
    property alias cfg_sensitivityPct: sensitivitySpin.value
    property alias cfg_smoothingPct: smoothingSpin.value
    property alias cfg_showControls: showControlsCheck.checked
    property alias cfg_showTitle: showTitleCheck.checked
    property string cfg_titleFontFamily: ""
    property alias cfg_titleFontSize: titleSizeSpin.value
    property alias cfg_titleScroll: titleScrollCombo.currentIndex

    // Plasma hands every page all config keys plus their defaults;
    // declare the ones this page doesn't use so it doesn't warn.
    property var cfg_barColor
    property var cfg_barGap
    property var cfg_gradientTopColor
    property var cfg_gradientDirection
    property var cfg_theme
    property var cfg_barRadius
    property var cfg_reflection
    property var cfg_reflectionRatio
    property var cfg_reflectionBlur
    property var cfg_lineWidth
    property var cfg_lineGlow
    property var cfg_peakCaps
    property var cfg_peakCapCustomColor
    property var cfg_peakCapColor
    property var cfg_barStyle
    property var cfg_deviceDefault
    property var cfg_barColorDefault
    property var cfg_barCountDefault
    property var cfg_barGapDefault
    property var cfg_sensitivityPctDefault
    property var cfg_smoothingPctDefault
    property var cfg_widgetWidthDefault
    property var cfg_gradientTopColorDefault
    property var cfg_gradientDirectionDefault
    property var cfg_themeDefault
    property var cfg_barRadiusDefault
    property var cfg_sidePaddingDefault
    property var cfg_reflectionDefault
    property var cfg_reflectionRatioDefault
    property var cfg_reflectionBlurDefault
    property var cfg_lineWidthDefault
    property var cfg_lineGlowDefault
    property var cfg_peakCapsDefault
    property var cfg_peakCapCustomColorDefault
    property var cfg_peakCapColorDefault
    property var cfg_barStyleDefault
    property var cfg_showControlsDefault
    property var cfg_showTitleDefault
    property var cfg_titleFontFamilyDefault
    property var cfg_titleFontSizeDefault
    property var cfg_titleScrollDefault

    // Same bundled fonts as main.qml, so the list and preview work even
    // if the config window is opened before the widget has loaded them.
    FontLoader { source: "../fonts/Doto.ttf" }
    FontLoader { source: "../fonts/Silkscreen-Regular.ttf" }

    ListModel { id: deviceModel }

    P5Support.DataSource {
        id: shell
        engine: "executable"
        connectedSources: []
        onNewData: (sourceName, data) => {
            const out = String(data["stdout"] || "")
            disconnectSource(sourceName)
            parseDevices(out)
        }
        function refresh() {
            // Force English field labels so we can match "Name:" / "Description:"
            connectSource("sh -c 'LANG=C LC_ALL=C pactl list sources'")
        }
    }

    function parseDevices(text) {
        deviceModel.clear()
        // Each "Source #N" starts a new block.
        const blocks = String(text).split(/\nSource #/)
        for (let i = 0; i < blocks.length; i++) {
            const block = blocks[i]
            const nameMatch = block.match(/\bName:\s*([^\n]+)/)
            if (!nameMatch) continue
            const name = nameMatch[1].trim()
            // Only output monitors are useful for visualizing playback.
            if (!name.endsWith(".monitor")) continue
            const descMatch = block.match(/\bDescription:\s*([^\n]+)/)
            const desc = descMatch ? descMatch[1].trim() : name
            deviceModel.append({ name: name, description: desc })
        }
        // If the saved device isn't currently present, append a placeholder
        // entry so the user can still see it selected.
        let idx = -1
        for (let i = 0; i < deviceModel.count; i++) {
            if (deviceModel.get(i).name === page.selectedName) { idx = i; break }
        }
        if (idx < 0 && page.selectedName) {
            deviceModel.append({
                name: page.selectedName,
                description: page.selectedName + " (not currently available)"
            })
            idx = deviceModel.count - 1
        }
        if (idx >= 0) {
            deviceCombo.currentIndex = idx
        } else if (deviceModel.count > 0) {
            deviceCombo.currentIndex = 0
            page.selectedName = deviceModel.get(0).name
        }
    }

    Component.onCompleted: {
        // Pull the initial saved value from the plasmoid config.
        page.selectedName = plasmoid ? (plasmoid.configuration.device || "") : ""
        shell.refresh()
    }

    Kirigami.FormLayout {
        RowLayout {
            Kirigami.FormData.label: i18n("Audio device:")
            ComboBox {
                id: deviceCombo
                Layout.preferredWidth: 420
                model: deviceModel
                textRole: "description"

                delegate: ItemDelegate {
                    width: deviceCombo.width
                    contentItem: ColumnLayout {
                        spacing: 0
                        Label {
                            Layout.fillWidth: true
                            text: model.description
                            elide: Text.ElideRight
                        }
                        Label {
                            Layout.fillWidth: true
                            text: model.name
                            elide: Text.ElideRight
                            opacity: 0.6
                            font.pixelSize: Kirigami.Theme.smallFont.pixelSize
                        }
                    }
                }

                onActivated: {
                    if (currentIndex >= 0 && currentIndex < deviceModel.count) {
                        page.selectedName = deviceModel.get(currentIndex).name
                    }
                }
            }
            Button {
                text: i18n("Refresh")
                icon.name: "view-refresh"
                onClicked: shell.refresh()
            }
        }

        Label {
            Layout.preferredWidth: 420
            wrapMode: Text.WordWrap
            text: i18n("Pick the monitor source for the output you want to visualize. The default sink's monitor is usually correct.")
            font.pixelSize: Kirigami.Theme.smallFont.pixelSize
            opacity: 0.75
        }

        Item { Kirigami.FormData.isSection: true }

        SpinBox {
            id: barCountSpin
            Kirigami.FormData.label: i18n("Frequency bands:")
            from: 4
            to: 128
            value: 32
            stepSize: 1
        }

        SpinBox {
            id: widthSpin
            Kirigami.FormData.label: i18n("Widget width (px):")
            from: 80
            to: 800
            value: 220
            stepSize: 10
        }

        SpinBox {
            id: sidePaddingSpin
            Kirigami.FormData.label: i18n("Side padding (px):")
            from: 0
            to: 64
            value: 6
            stepSize: 2
        }

        SpinBox {
            id: sensitivitySpin
            Kirigami.FormData.label: i18n("Sensitivity:")
            from: 25
            to: 400
            value: 100
            stepSize: 5
            textFromValue: function(v) { return (v / 100.0).toFixed(2) + "x" }
            valueFromText: function(t) { return Math.round(parseFloat(t) * 100) }
        }

        SpinBox {
            id: smoothingSpin
            Kirigami.FormData.label: i18n("Smoothing:")
            from: 0
            to: 95
            value: 75
            stepSize: 5
            textFromValue: function(v) { return (v / 100.0).toFixed(2) }
            valueFromText: function(t) { return Math.round(parseFloat(t) * 100) }
        }

        Item { Kirigami.FormData.isSection: true }

        CheckBox {
            id: showControlsCheck
            Kirigami.FormData.label: i18n("Media player:")
            text: i18n("Show player controls")
        }

        CheckBox {
            id: showTitleCheck
            text: i18n("Show media title above the bars")
        }

        ComboBox {
            id: titleFontCombo
            Kirigami.FormData.label: i18n("Title font:")
            Layout.preferredWidth: 260
            enabled: showTitleCheck.checked
            textRole: "text"
            valueRole: "value"
            // Bundled fonts first, then everything installed.
            model: {
                const bundled = ["Doto", "Silkscreen"]
                const items = [
                    { text: i18n("System default"), value: "" },
                    { text: i18n("Doto (dot matrix)"), value: "Doto" },
                    { text: i18n("Silkscreen (pixel)"), value: "Silkscreen" },
                ]
                for (const f of Qt.fontFamilies()) {
                    if (bundled.indexOf(f) < 0) items.push({ text: f, value: f })
                }
                // Keep a saved family selectable even if it is no longer installed.
                if (page.cfg_titleFontFamily !== ""
                        && !items.some(i => i.value === page.cfg_titleFontFamily)) {
                    items.push({ text: page.cfg_titleFontFamily, value: page.cfg_titleFontFamily })
                }
                return items
            }
            Component.onCompleted: currentIndex = Math.max(0, indexOfValue(page.cfg_titleFontFamily))
            onActivated: page.cfg_titleFontFamily = currentValue
        }

        SpinBox {
            id: titleSizeSpin
            Kirigami.FormData.label: i18n("Title size (px):")
            enabled: showTitleCheck.checked
            from: 0
            to: 48
            value: 0
            textFromValue: function(v) { return v === 0 ? i18n("Auto") : String(v) }
            valueFromText: function(t) { const v = parseInt(t); return isNaN(v) ? 0 : v }
        }

        ComboBox {
            id: titleScrollCombo
            Kirigami.FormData.label: i18n("Long titles:")
            Layout.preferredWidth: 260
            enabled: showTitleCheck.checked
            model: [
                i18n("Cut off with …"),
                i18n("Scroll in a loop"),
                i18n("Scroll back and forth")
            ]
        }

        Label {
            Kirigami.FormData.label: i18n("Preview:")
            visible: showTitleCheck.checked
            text: "Artist — Track title 0123"
            font: page.cfg_titleFontFamily === "" && titleSizeSpin.value === 0
                ? Kirigami.Theme.smallFont
                : (titleSizeSpin.value > 0
                    ? Qt.font({ family: page.cfg_titleFontFamily || Kirigami.Theme.smallFont.family,
                                pixelSize: titleSizeSpin.value })
                    : Qt.font({ family: page.cfg_titleFontFamily,
                                pointSize: Kirigami.Theme.smallFont.pointSize }))
        }
    }
}
