# ZenFlow

An offline Omarchy bar plugin for breathing, meditation, soundscapes and mindful breaks. Version 0.7.0 includes guided breathing, local audio playback, meditation and optional break reminders.

## Installation

Requires Omarchy Shell and its Qt Quick and Quickshell modules. Targets Omarchy 4.5 and 4.6+ with Qt 6.12. During an active exercise the bundled Omarchy helper `omarchy-hyprland-session-locked` checks the compositor every two seconds. A lock, indeterminate result or long timing gap pauses the session. Resume manually. Timers stop while paused or idle.

From the project directory, install a fresh copy:

```sh
plugin_dir="${XDG_CONFIG_HOME:-$HOME/.config}/omarchy/plugins/gruut.zenflow"
mkdir -p "$(dirname "$plugin_dir")"
mkdir "$plugin_dir" && cp -r manifest.json *.qml *.js assets LICENSE README.md "$plugin_dir/"
omarchy plugin validate "$plugin_dir"
omarchy-shell shell rescanPlugins
# Discovery runs asynchronously. Wait for the ID before enabling it.
for attempt in {1..30}; do
  omarchy plugin list --json | jq -e 'any(.[]; .id == "gruut.zenflow")' >/dev/null && break
  sleep 0.5
done
printf '%s' 'Bar section (left, centerBegin, center, centerEnd, tray, right) [right]: '
read -r zenflow_section
omarchy plugin enable gruut.zenflow --section "${zenflow_section:-right}"
```

## Usage

Click the leaf in the bar to choose a mode. Open **Settings** to choose which page opens on the next click. **Back** returns to the mode list. Escape or clicking outside closes the panel. The preference is stored in the plugin's own bar entry. Settings offers English (default) and Czech. Optional local statistics count completed sessions and their duration from the time collection is enabled. Review daily, seven-day and lifetime totals and history, or erase all history in Settings. Data stays in the XDG configuration directory under zenflow/profile.ini.

In **Breathing**, select a pattern and a cycle or minute limit. Choose **New** to save a custom pattern or **Edit** to change or delete it. Inhale and exhale take 1–60 seconds. Holds can be zero. Choose Circle, Bloom, Box or Wave under **Visualization**, including while an exercise is running. Bloom opens and closes with your breath. Box traces one lap per cycle. Wave shows the timing of your pattern and marks your current position. Reduced motion keeps text guidance and unloads the visualization. An exercise continues when you close the panel and can be controlled from another monitor.

In **Meditation**, pick a duration or enter 1–180 minutes. Start, pause and resume from any monitor. Hide the countdown or enable a start or end tone. **Focus mode** opens on the initiating monitor. Escape or **Exit focus mode** returns to the desktop while the timer continues. Use **Background music…** to select a Soundscapes track. Music has its own playback controls and sleep timer.

In **Soundscapes**, choose a category and add files or a folder. Folder import adds supported files directly inside the selected directory. Choose a track and press **Play**. Playback continues when the panel closes and can accompany breathing. The sleep timer stops playback after the selected interval. **Audio settings** controls the music volume, fade duration and optional breathing cues with independent volume. File references and preferences are stored in the XDG configuration directory under `zenflow/audio.ini`. Imported audio is never copied.

Audio requires Qt Multimedia, its FFmpeg backend and a working output device. Accepted extensions are OGG, Opus, MP3, FLAC and WAV. Decoding depends on the codec inside each file. The optional module is loaded separately from the breathing timer. The bundled phase cue and its provenance are listed in [audio credits](assets/audio/LICENSE.md).

In **Mindful Break**, reminders start disabled. Choose a work interval (1–240 minutes, default 60) and snooze time (1–60 minutes, default 5). Reminders alternate between eye rest and stretching. Use the notification actions to snooze or start one minute of Relaxation breathing. The same controls are available in the panel. Five minutes of inactivity or a breathing/meditation session resets the work interval. A locked or unreadable compositor state skips that reminder. Normal transient notifications respect Omarchy Do Not Disturb. Delivery uses `notify-send` (libnotify), `timeout` (coreutils) and the Omarchy lock helper.

If the leaf is missing, check the plugin ID in `omarchy plugin list --json` and confirm it is enabled in the bar layout.

## Removal

```sh
omarchy plugin remove gruut.zenflow
```

## Development

See [architecture](docs/ARCHITECTURE.md) and [contributor instructions](AGENTS.md). Code is licensed under MIT.

To import a local sound pack, choose its destination category in Soundscapes and select **Import sound pack**. See [pack layout and licensing](assets/audio/LICENSE.md).
