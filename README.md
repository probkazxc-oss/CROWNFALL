# CROWNFALL

Offline-first medieval fantasy lane battler inspired by the core match structure of Clash Royale.

## Project direction

- Portrait mobile game.
- Colorful stylized 3D medieval fantasy.
- Two-lane arena with a river, bridges, and three towers per side.
- Card-based unit, building, and spell deployment.
- Elixir resource that regenerates during a match.
- Offline matches against bots.
- Local multiplayer over the same Wi-Fi network or a phone hotspot.
- No online matchmaking, accounts, cloud progression, or mandatory internet.

## Technology

- Godot 4
- GDScript
- Android as the primary target
- GitHub for source control and backups

## First milestone

Create a runnable arena prototype with a portrait camera, river, bridges, six placeholder towers, elixir counter, and a button that deploys a basic knight. This is a greybox prototype: placeholder geometry comes before final art.

## Project structure

- `scenes/` - Godot scenes
- `scripts/` - gameplay scripts
- `assets/` - art, audio, and fonts
- `docs/` - design notes and technical decisions

## Android build

Every push to the default branch starts the Android debug APK workflow. It exports an ARM64 debug APK and uploads it as the `CROWNFALL-Android-debug` artifact for 14 days.

To download it on a phone:
1. Open the repository's **Actions** tab.
2. Open the latest **Build Android APK** run.
3. Under **Artifacts**, download `CROWNFALL-Android-debug`.
4. Extract the ZIP and install the APK. Android may ask you to allow installs from the browser or file manager.

The debug APK is for testing, not a Play Store release. Its signing key is temporary and must not be used for future release builds.

## Run locally

Open this repository folder in Godot 4 and press F6/F5, or import `project.godot` in the Godot Project Manager.
