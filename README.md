# Wavebar

A real-time audio spectrum visualizer for the KDE Plasma 6 panel.

![Wavebar in the panel](bars.png)

It taps a PipeWire / PulseAudio monitor source via `parec`, runs an FFT in a small Python daemon, and serves the resulting magnitudes over a localhost HTTP endpoint that the QML widget polls at ~30 Hz.

## Themes

- **Default** — bars rising from the baseline, with optional blurred reflection
- **Centered** — bars extending symmetrically up and down from the centre
- **Line** — single oscilloscope-style curve, with optional CRT-glow trail

Each bar theme can be rendered as solid bars or vintage VU-style segmented blocks, and supports Winamp-style peak caps that rest on the bar, hold briefly and then fall, in the bar colours or a colour of their own. Bars, gaps and caps are laid out on the screen's device-pixel grid, so they stay even at fractional scaling.

## Media player

Optionally, Wavebar shows play/pause and next buttons for the active media player (via MPRIS) and the current track title above the bars. The title font is selectable — the bundled **Doto** (dot matrix) and **Silkscreen** (pixel) fonts or any installed font — and long titles can scroll in a loop or back and forth.

## Requirements

- KDE Plasma **6.0+**
- `parec` (from `pulseaudio-utils` or `pipewire-pulse`)
- `python3` with `numpy`
- `kpackagetool6`

## Install

```sh
./install.sh
```

Then restart plasmashell:

```sh
systemctl --user restart plasma-plasmashell.service
```

Right-click the panel → **Add or Manage Widgets…** → search "Wavebar".

## Configuration

Right-click the widget → **Configure…**

- **General** — pick the audio monitor source, number of frequency bands, widget width, sensitivity, smoothing, media player controls and track title (font, size, scrolling)
- **Theme** — theme, colours / gradient direction, bar style, peak caps and their colour, theme-specific options

The default sink's `.monitor` source is usually the right pick for visualising whatever is currently playing.

![General settings](general-settings.png)

![Theme settings](theme.png)

## License

MIT. The bundled fonts are licensed under the SIL Open Font License 1.1 (see `package/contents/fonts/*-OFL.txt`).
