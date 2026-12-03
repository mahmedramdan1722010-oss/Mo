# Export output

Export presets are defined in `../export_presets.cfg`:

- Windows Desktop → `export/windows/HAMO_RACING.exe`
- Linux → `export/linux/HAMO_RACING.x86_64`
- macOS → `export/macos/HAMO_RACING.zip`
- Android → `export/android/HAMO_RACING.apk`
- iOS → `export/ios/HAMO_RACING.ipa`

No binaries are committed here. Install the matching Godot export templates, then use **Project → Export**. Android Internet permission is disabled in the preset. iOS signing and store publishing require Apple tooling and credentials that are intentionally not stored in this repository.