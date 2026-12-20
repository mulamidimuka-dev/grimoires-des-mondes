# Grimoire des Mondes
**BLIZZARD GAME STUDIO** · Godot 4.3 · Native 3D Android · 0% HTML

## Included
- Third-person arena action RPG with mobile joystick and touch combat controls.
- Slash combo timing, area skill, dash, enemy AI, wave progression and guardian boss encounters.
- Four realms with procedural pagoda architecture and environmental dressing.
- Optional GLB model slots for hero, katana, enemy, boss and castle. Missing models fall back to built-in 3D preview meshes.
- GitHub Actions workflow for an arm64 Android debug APK and SHA-256 checksum.

## Local run
Open the repository in Godot 4.3.stable and run `scenes/Main.tscn`.

## Android build
The workflow installs Godot 4.3, export templates, Java 17 and Android SDK 34, then uploads `GrimoireDesMondes.apk` as an Actions artifact. This is a **debug APK**, not a production-signed release.

## Optional models
Add `hero.glb`, `katana.glb`, `enemy.glb`, `boss.glb` and `castle.glb` to `assets/models/`. The connected Dropbox search found GLB assets, but none matching these five requested roles/names. No invented or expiring Dropbox links are embedded.

## Status
- IMPLEMENTED: Godot project scaffold, gameplay loop, touch UI, optional model loading and CI workflow.
- BUILD SUCCEEDED: awaiting first GitHub Actions run.
- TESTED / VALIDATED: not claimed until CI and device checks pass.
