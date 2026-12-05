# ZenFlow architecture proposal

The installed reference is Omarchy 4.5.0-3, Quickshell 0.3.2.r7 and Qt 6.12.0. The installed shell/plugins/README.md and plugins/services/media demonstrate a service plus a bar widget. The media widget uses privileged first-party lookup. ZenFlow will resolve only gruut.zenflow through PluginShellApi.serviceFor and handle an unavailable service during loading.

Each monitor gets a lightweight bar button and an on-demand panel. One shell-managed service owns session deadlines, pause state, audio and reminder schedules across monitors. Closing a panel destroys its visual work while the session continues. On an unexpected timing gap pause at the last known progress. Verify lock and suspend event availability before enabling background behaviour that depends on them.

Use Ui.BarWidget and qualified Commons tokens. On 4.5 the base exposes vertical and fixedEdge. Read foreground through the scoped bar facade. Feature-detect newer fullscreen and foreground properties and test on 4.6. Use right as the initial bar section. Anchor the focus window only to the initiating screen and close it with Escape.

Store user preferences through scoped updateEntryInline where round-trip testing confirms plugin-wide persistence. Store custom presets, library references and opt-in history in versioned plugin-owned XDG data. Validate ranges, canonical local file paths and saved data on load. Persist defaults separately from session state.

Load QtMultimedia on demand. QtMultimedia and its FFmpeg backend are installed locally. Use one music player and separate cue output. Test decoding with actual local fixtures before documenting format support. Keep the timer usable when the backend fails. Record provenance before distributing audio.

Release dependencies are Omarchy Shell, its Quickshell runtime, Qt Quick and the shipped shell UI modules. QtMultimedia and a working output backend are optional for audio. Git and qmllint are development tools. No network service is required.

Phase 7 uses a per-plugin language preference and a Czech dictionary with English fallback. Stable English identifiers remain in storage. Completed sessions store their completion timestamp, mode and active duration in a local profile. Collection defaults to off. Disabling collection preserves existing history until explicitly cleared.

For procedural sound, rain, ocean surf, pink/brown noise and harmonic tones can be rendered once to loopable local WAV files and imported as a pack. A continuous QML/JavaScript audio synthesis loop would consume resources in the desktop shell. Live synthesis and bundled recordings are deferred until loop quality, licenses and CPU cost can be evaluated.
