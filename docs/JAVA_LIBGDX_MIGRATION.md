# Java + LibGDX migration plan

Status: approved direction; implementation has not started yet.

## Product target

CROWNFALL is an Android-first, portrait, Clash Royale-inspired lane battler. The first multiplayer milestone is two human players cooperating on the same team against one AI opponent over the same Wi-Fi network or a phone hotspot. No account, internet matchmaking, relay, or hosted game server is required.

The existing Godot project on `main` remains intact as a reference/prototype. Java work is isolated on the `java-libgdx` branch.

## Technology direction

- Java 21.
- LibGDX for the game client and rendering.
- Android backend as the primary runtime; desktop backend may be used for fast development and automated smoke tests.
- Gradle build, with Android APKs produced by GitHub Actions.
- Local network transport implemented as a separate module, not mixed into rendering or battle rules.

The existing crforge project uses Java 21 and LibGDX 1.14.2. Its `core` module is headless and has no GUI dependency; its `desktop` module is a desktop-only LWJGL3 visualizer. The desktop visualizer is not an Android client and must not be copied as the mobile app.

## crforge integration assessment

Repository: https://github.com/voonhous/crforge  
License: Apache-2.0. Preserve its LICENSE and NOTICE if source is copied or redistributed.

Potential reuse:
- The headless `core` battle simulator.
- Its battle timing, targeting, pathfinding, projectiles, effects, and replay/conformance tests, subject to the core's fidelity ledger and compatibility limits.
- The existing Java/LibGDX knowledge and rendering patterns as references, not as a ready-made mobile UI.

Important constraints:
- crforge requires Java 21.
- The battle core reads game tables. Those tables are not shipped in the repository; the upstream build creates them from game client files or an opt-in asset CDN source.
- Do not commit extracted game tables, client assets, copyrighted models, textures, sounds, or copied Clash Royale UI.
- Do not bundle or redistribute game-derived data until its permitted use and distribution are established. Prefer original CROWNFALL data/assets where feasible.
- The upstream project explicitly asks ports/reimplementations to cite the exact source file and commit. Before copying or porting any class, pin the upstream commit and add a source attribution comment to each ported module.
- The upstream simulator is a 1v1 battle engine, not a local co-op networking implementation. Co-op must be built separately.

A proof-of-concept must first establish that the core can compile for Android, load the required data in an allowed way, and run a complete battle without desktop-only dependencies. If any of those checks fail, isolate a small adapter or port only the required mechanics; do not silently replace exact mechanics with guesses.

## Planned modules

- `core`: CROWNFALL application/game rules and adapters; no UI or socket dependencies.
- `android`: Android launcher, lifecycle, permissions, and APK packaging.
- `desktop` (optional): desktop LibGDX launcher for development.
- `network`: host/client transport, LAN discovery, protocol messages, reconnect handling.
- `assets`: original CROWNFALL art, UI, audio, fonts, and configuration only.
- Upstream crforge core: isolated dependency/source module behind a CROWNFALL adapter, pending Android and data-source validation.

## First playable milestones

1. **Build foundation:** create a minimal LibGDX Android app and verify a debug APK through GitHub Actions.
2. **Arena shell:** portrait camera, two lanes, river/bridges, six placeholder towers, touch input, and original placeholder art.
3. **Battle core spike:** integrate or adapt the simulator; verify one deterministic battle and card deployment. Keep the upstream engine behind an adapter.
4. **Offline match:** player versus a basic AI, elixir, hand/deck cycle, towers, match timer, and win/lose conditions.
5. **LAN co-op:** host creates a room; client joins by discovery or local IP. Host is authoritative and runs the battle simulation/AI. Client sends validated card-placement commands; host replicates snapshots/events.
6. **Two-device verification:** test on two physical Android devices, including hotspot mode, invalid actions, disconnects, reconnects, and match completion.

## LAN architecture

- One device is the host and sole owner of authoritative match state.
- The second device is a client on the same local network.
- The host validates every command: protocol version, player/team, card availability, elixir, hand cycle, and placement legality.
- The host alone advances combat and AI. Clients never run a second authoritative simulation.
- Send compact, versioned state snapshots plus ordered events/acknowledgements. Rendering interpolation is client-side only.
- LAN discovery is a convenience; manual local-IP entry is the fallback.
- No cloud dependency is introduced.

## Engineering rules

- Keep game rules, rendering, Android lifecycle, and networking separated.
- Store card/tower/unit definitions as data, with source/version notes for numeric values.
- Preserve deterministic integer-tick simulation where supported.
- Add unit tests for elixir, card cycle, placement validation, targeting, tower damage, match resolution, and network command validation.
- Never claim an APK or two-device multiplayer works until the workflow succeeds and the app has been tested on physical devices.
- Do not replace the Godot `main` branch or merge the Java branch until the Java build and feature parity are demonstrated.
