# ZenFlow

A local, privacy-first Omarchy Shell bar widget and background service for **guided breathing**, **meditation**, **local soundscapes**, **mindful break reminders**, and **weekly wellness statistics**.

- **100% offline & local** — no accounts, no telemetry, no network requests.
- **Theme-aware UI** — adapts live to your Omarchy palette, typography, spacing, and Hyprland corner rounding.
- **Multi-monitor & persistent sessions** — timers, audio playback, and break schedules run in a single shell service across all monitors.
- **Bilingual UI** — English (default) and Czech (`cs`), switchable in Settings.

---

## Screenshots

| Home & Active Session | Weekly Charts |
| --- | --- |
| ![ZenFlow home panel](docs/screenshots/home.png) | ![ZenFlow weekly charts](docs/screenshots/charts.png) |

---

## Features

- **Breathing**
  - Built-in presets (*Relaxation*, *Box Breathing*, *4-7-8*, *Balanced Breathing*) plus a custom pattern editor (1–60 s inhale/exhale, 0–60 s holds).
  - Cycle or minute session limits with pause, resume, restart, and automatic pause on session lock or suspend.
  - Four synchronized visualizations (*Circle*, *Bloom*, *Box*, *Wave*) and a *Reduced motion* mode.
- **Meditation**
  - Quick duration presets (`1`–`30 min`) or custom lengths (`1`–`180 min`).
  - Optional hidden countdown, start/end chimes, and a single-screen **Focus mode** overlay (`Escape` to exit without stopping the timer).
- **Soundscapes**
  - Local audio library organized by category (*Custom Library*, *Deep Calm*, *Forest*, *Ocean*, *Rain*, *Zen Garden*, *Space*, *Meditation*).
  - Import individual files, folders, or licensed local sound packs (`LICENSE.md` + supported tracks).
  - Live volume slider, repeat track, sleep timer, fade duration, and independent breathing cue volume.
- **Mindful Break**
  - Opt-in desktop reminders alternating between *Rest* (eyes) and *Stretch* at configurable intervals (`1`–`240 min`) and snooze durations (`1`–`60 min`).
  - Notification actions for starting a break, snoozing, or launching a 1-minute *Relaxation* breathing session.
  - Automatically pauses countdowns during active sessions, 5+ minutes of user idle time, or screen lock, and respects Omarchy Do Not Disturb.
- **Weekly Charts & Local Statistics**
  - Opt-in completion tracking (disabled by default) with weekly donut breakdown, daily bar chart, and best days per mode.
  - Confirmed one-click history erasure in Settings.

---

## Requirements & Dependencies

### Core Runtime
- **Omarchy** `4.5` or `4.6+` (`omarchy-shell` / Quickshell)
- **Qt** `6.12` (Qt Quick, Qt Core)
- **Nerd Font** (Omarchy's default `monospace` fontconfig alias, e.g. *JetBrainsMono Nerd Font*, for bar and panel icons)

### Optional Dependencies
- **Qt Multimedia** (`qt6-multimedia` + FFmpeg backend) and a working audio output device — required for Soundscapes playback and breathing/meditation chimes (`OPUS`, `OGG`, `MP3`, `FLAC`, `WAV`). Timers and visuals work without audio.
- **`libnotify`** (`notify-send`) and **`coreutils`** (`timeout`) — used by Mindful Break desktop notifications.
- **`omarchy-hyprland-session-locked`** — bundled with Omarchy to pause active breathing sessions and suppress break notifications while locked.

---

## Installation

### From GitHub (Recommended)

Install and enable directly via the Omarchy CLI:

```sh
omarchy plugin add https://github.com/Morganczech/omarchy-zenflow.git --enable
```

If you omit `--enable`, you can enable it afterwards and choose a bar section (`left`, `centerBegin`, `center`, `centerEnd`, `tray`, or `right`):

```sh
omarchy plugin enable gruut.zenflow --section right
```

### Updating

```sh
omarchy plugin update gruut.zenflow
```

### Manual Installation (Local Checkout)

Copy the repository files into your Omarchy plugins directory (without symlinks), validate, and rescan:

```sh
plugin_dir="${XDG_CONFIG_HOME:-$HOME/.config}/omarchy/plugins/gruut.zenflow"
mkdir -p "$plugin_dir"
cp -r manifest.json *.qml *.js assets LICENSE README.md "$plugin_dir/"

omarchy plugin validate "$plugin_dir"
omarchy-shell shell rescanPlugins

for attempt in {1..30}; do
  omarchy plugin list --json | jq -e 'any(.[]; .id == "gruut.zenflow")' >/dev/null && break
  sleep 0.5
done

omarchy plugin enable gruut.zenflow --section right
```

---

## Usage

1. Click the **leaf icon** (`󰌪`) in your bar to open the ZenFlow panel.
2. When an exercise, meditation timer, break, or sleep timer is running, the bar widget displays the active countdown and highlights with your theme accent color.
3. Press **`Escape`** or click outside the panel to close it without interrupting active sessions or audio playback.
4. Open **Settings** (`⚙`) to:
   - Choose the **default page** opened when clicking the bar widget (`Open ZenFlow on`).
   - Switch UI **Language** (`English` / `Čeština`).
   - Enable or disable **Save completed sessions** and clear stored history.

### Importing Local Sound Packs

ZenFlow indexes local audio files by reference without copying them:

1. Place supported audio files (`.opus`, `.ogg`, `.mp3`, `.flac`, `.wav`) and a `LICENSE.md` file inside a single folder (see [audio credits](assets/audio/LICENSE.md) for the expected format).
2. In **Soundscapes**, choose a target category and click **Import sound pack**.
3. Keep the pack folder in place on disk.

---

## Data & Privacy

All preferences, library references, and opt-in statistics stay strictly on your machine:

- **Default start page**: stored inline in the widget's Omarchy bar entry (`shell.json`).
- **Plugin settings & history**: stored under `${XDG_CONFIG_HOME:-$HOME/.config}/zenflow/` (`audio.ini`, `reminders.ini`, `profile.ini`).

---

## Troubleshooting

- **Bar icon does not appear after installation**
  - Verify the plugin is discovered and enabled: `omarchy plugin list --json | jq '.[] | select(.id == "gruut.zenflow")'`.
  - Confirm `gruut.zenflow` is placed in a bar layout section in `~/.config/omarchy/shell.json`.
- **No audio or playback errors in Soundscapes**
  - Ensure `qt6-multimedia` with FFmpeg support and an active PipeWire/PulseAudio output sink are available.
  - Verify the imported file paths still exist locally.
- **Break notifications do not appear**
  - Check that `notify-send` (`libnotify`) is installed and Omarchy Do Not Disturb is not suppressing normal notifications.

---

## Removal

Remove the plugin cleanly with the Omarchy CLI:

```sh
omarchy plugin remove gruut.zenflow
```

To also delete locally saved settings, track references, and statistics:

```sh
rm -rf "${XDG_CONFIG_HOME:-$HOME/.config}/zenflow"
```

---

## Development

- **Architecture & Roadmap**: see [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) and [docs/ROADMAP.md](docs/ROADMAP.md).
- **Manifest validation**:
  ```sh
  omarchy plugin validate .
  ```
- **QML linting** (with `qs` mapped to `/usr/share/omarchy/shell`):
  ```sh
  qmllint -I <import-root-containing-qs> *.qml
  ```
- **Unit & visual tests** (Qt 6.12 `qmltestrunner`):
  ```sh
  QT_QPA_PLATFORM=offscreen qmltestrunner -input tests
  ```

---

## License

- Source code is licensed under the [MIT License](LICENSE).
- Bundled audio provenance and pack licensing guidelines are documented in [assets/audio/LICENSE.md](assets/audio/LICENSE.md).
