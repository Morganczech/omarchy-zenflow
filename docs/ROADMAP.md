# Development roadmap

Each phase ends with a test report and maintainer approval.

| Phase | Deliverable | Acceptance check |
| --- | --- | --- |
| 0 | Runtime inspection and design | Review compatibility assumptions and approve the plan |
| 1 | Schema v1 manifest, MIT license, themed launcher, four mode entries, settings page | Validate, lint, rescan, inspect horizontal and vertical bars on two monitors |
| 2 | Shared breathing timer, four presets, custom presets, circle and reduced motion | Verify timing, pause, restart, zero-length phases, lock and suspend |
| 3 | Bloom, box and wave | Verify phase synchronisation and idle CPU usage |
| 4 | Local audio, cues, fades and license register | Exercise missing backend, damaged files and plugin unload |
| 5 | Meditation and single-screen focus mode | Exercise Escape, pause and concurrent music |
| 6 | Optional break reminders and snooze | Verify DND, idle and lock handling or document capability limits |
| 7 | Local statistics, English/Czech UI, optional sound packs and procedural audio feasibility | Verify erasure, fallback translations and resource budget |
| 8 | Marketplace packaging, documentation and screenshots | Verify installation, update, removal, security baseline and both target runtimes |

Phase 0 findings: the packaged runtime omits docs/omarchy-shell.md. The installed facades and plugin references were inspected instead. Omarchy 4.6 runtime testing, Breathe source identification and live audio playback are outstanding. Initialise the requested Git branch when writable repository metadata is available.

Phase 1 implementation: the launcher, four mode pages, native anchored panel and start-page preference are present. A staged installation passed manifest validation and Qt 6.12 qmllint with an extra import root mapping qs to the installed shell. No links are included in the plugin. The live installation directory and Git metadata are read-only in the development session. Rescan and listing could not reach the shell. Live layout, preference persistence, multi-monitor and 4.6 checks remain pending.

Phase 2 implementation: the shared breathing session, preset editor, cycle and duration limits, circle and reduced motion are implemented. The Qt 6.12 offscreen tests cover preset validation, phase boundaries, missed ticks, pause, restart and completion. The installed Omarchy lock helper is checked only during a running session. Actual suspend, compositor lock, multi-monitor operation and configuration round trips still need a live shell.

Phase 3: Circle, Bloom, Box and Wave read the same session position. Selection persists in the widget settings. The visual is unloaded when its panel is closed or reduced motion is enabled. Offscreen Qt 6.12 tests exercised all four rendered styles, stable paused frames and transitions with skipped holds. Manifest validation and QML lint passed on 4.5. Live monitor and 4.6 checks remain pending.

Phase 4: a lazy Qt Multimedia player shares a local library and playback state across monitors. The player supports file and folder imports, category selection, previous/next, repeat, sleep timer, independent cue/music gain and adjustable fades. Library filtering and lazy loading passed offscreen tests. FFmpeg decoded generated Ogg Vorbis, Opus, MP3, FLAC and WAV fixtures. The live audio tests for missing and damaged tracks were blocked during PulseAudio initialization in the development sandbox. Audible playback, cue/music mixing, fades and unload still need a desktop session.

Phase 5: a shared meditation timer supports presets and custom durations, independent start/end cues, hidden time and a focus surface on the initiating output. Escape or the exit button dismisses focus without stopping the session. Timer lifecycle, limits, completion signals and focus-state independence passed offscreen tests on Qt 6.12. Single-output placement, live Escape handling and concurrent audible playback await desktop verification.

The maintainer confirmed Focus Mode with concurrent music and countdown on Omarchy 4.5. Phase 6 adds opt-in break notifications, snoozing and one-minute breathing. Schedule tests cover disabled state, repeat delivery, snooze, idle return and interval changes. Desktop notification actions, lock suppression and DND still require live verification on the target runtimes.

Phase 7 adds English/Czech UI, opt-in local completion history with daily, seven-day and lifetime summaries, confirmed erasure, and local sound pack import. Generated noise and ambient loops can use the same local pack format; live synthesis is deferred. Offscreen tests cover localization fallback, recording opt-in, aggregation, erasure, pack validation and deduplication. Live testing of translated layouts and import on Omarchy 4.6 remains pending.
