# CROWNFALL Unity migration track

This folder belongs to the separate unity-migration branch. The existing Godot game on main is left untouched as a working backup.

## Base project

The Android workflow checks out a pinned snapshot of:

- Repository: https://github.com/Zagrava-Internship/definitely-not-clash-royale
- Source commit: 6f1807c4e652648305c5a39865309a0f3ac833a6
- Unity version declared by its README: 6000.0.51f1
- Main scene: Assets/Scenes/BattleScene.unity

The base already contains a complete Unity project structure, battle scene, grid/pathfinding, units, towers, cards/deck, mana, and a simple CPU opponent. The source manifest also includes Netcode for GameObjects 2.4.3.

The Unity project is checked out during CI into UnityProject/; its large imported assets are not copied into the Godot branch. The small build overlay in this folder changes the Android application identity and creates an APK.

## Current status

- [x] Isolated Unity migration branch created.
- [x] Base project pinned to a specific upstream commit.
- [x] Android build workflow added.
- [x] Android build entry point configured for an ARM64 APK.
- [x] Offline source-preparation script passed in GitHub Actions on the pinned upstream project.
- [ ] Unity Editor import and compile completed.
- [ ] First Unity Android APK built.
- [ ] Offline behaviour verified on a real Android device.
- [ ] Host / Join local-network co-op implemented.
- [ ] Two-device hotspot test passed.

The bot and gameplay logic are local code, and the inspected gameplay scripts do not call a remote game backend. The CI preparation step removes the unused Ads, Analytics, Purchasing, Collaboration and Multiplayer Center package dependencies and disables Unity Connect/service startup. Netcode for GameObjects and its Unity Transport dependency are retained for direct local-network co-op. The source-preparation step has passed in GitHub Actions, but the offline claim is not considered device-tested until the APK is built and launched with mobile data and Wi-Fi internet access disabled.

## Important asset notice

The upstream project uses MIT for its source code. Its README also credits smlbiobot/cr-assets-png; that repository describes its images as assets extracted from the Clash Royale APK. Those images are not made MIT-licensed by the project's code license. This branch is private for personal prototyping. Do not publish or redistribute builds containing those extracted visuals; replace them with original or properly licensed art, or obtain the relevant rights, before any public release.

## Android CI requirements

The workflow uses GameCI and a Unity Personal license. GameCI's current activation instructions require a one-time manually activated Unity Personal .ulf license file. Store the following as GitHub Actions repository secrets; never paste credentials into chat or commit them:

- UNITY_LICENSE: complete contents of the activated .ulf file.
- UNITY_EMAIL: email for the Unity account.
- UNITY_PASSWORD: password for the Unity account.

The .ulf file is normally produced through Unity Hub on a computer. At the latest CI check, these secrets were absent: source preparation passed, and the Unity build step was skipped. A successful APK build therefore cannot yet be claimed. The workflow runs automatically on every push to `unity-migration` and can also be started manually from the GitHub Actions page using **Run workflow**. After the three secrets are configured, start it manually or push a commit; it will run source preparation and then the Unity Android build. The APK will be uploaded as the `CROWNFALL-Unity-Android` artifact.

The APK uses package ID com.crownfall.unity, so it installs separately from the existing Godot build. The current first-build path uses Unity's default debug signing; a persistent private keystore must be configured before relying on seamless install-over-old updates.

## Co-op status

The intended two-device design and the verification checklist are in COOP_PLAN.md. The presence of Netcode for GameObjects in the package manifest does not mean multiplayer is active yet.
