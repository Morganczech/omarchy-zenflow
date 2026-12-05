# ZenFlow development

Use English for code, commits and public documentation. Communicate with the maintainer in Czech. Work on feature/zenflow-core. Obtain approval after each roadmap phase and before pushing, merging, releasing or publishing.

Target Omarchy 4.5 and 4.6+ with Qt 6.12. Run inside omarchy-shell. Use the plugin's scoped facade and qualified QML imports. Keep settings, audio and statistics local. Use the MIT license for code and document redistribution rights for each bundled recording.

Keep the distributable plugin at repository root with no symlinks. Test a real directory at ~/.config/omarchy/plugins/gruut.zenflow. Run omarchy plugin validate, qmllint with the installed shell import path, then rescan and verify the plugin ID in the JSON list. Repeat runtime tests on both target versions before claiming compatibility.
