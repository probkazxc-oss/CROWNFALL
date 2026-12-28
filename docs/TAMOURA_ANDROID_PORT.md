# Tamoura Android port investigation

## Selected upstream

- Repository: https://github.com/Tamoura/clash-royale-clone
- Upstream default branch: `main`
- Technology: TypeScript, Vite, Three.js, Web Audio, Vitest.
- Gameplay: 3D low-poly arena, AI opponent, deck/elixir/tower battle loop.
- The upstream project states its art and audio are original and does not use Supercell assets.

## Important verified limitations

1. This is a browser game, not a native Android project. The Android experiment wraps the built web app with Capacitor.
2. The solo AI battle is local to the app. It should not need a network connection once packaged, but this must be verified on a real phone.
3. Android friend matches now use an embedded WebSocket relay hosted by one phone. The host chooses **Host a game**, then shares the displayed Wi-Fi IPv4 address and room code. The other phone enters the host IPv4 address **without `:3110`** plus the room code using **Join**; the app adds port 3110 automatically. Both devices must be on the same Wi-Fi network or one phone's hotspot; no internet server or PC is required. The host app must stay running in the foreground while hosting. The Android host advertises only private IPv4 addresses, with Wi-Fi/hotspot interfaces first; if more than one candidate is shown, try them in order. The browser/desktop development route still uses `npm run play` and its Node.js relay.
4. The upstream repository currently has no LICENSE file. Do not publish, redistribute, or merge upstream source into a public derivative until its author clarifies reuse permissions. The build workflow is retained in this private repository for technical evaluation only.
5. The upstream project is not an exact Supercell client and uses original low-poly art/audio.

## Android build experiment

Workflow: `.github/workflows/tamoura-android.yml`

## Mobile performance tier

The idle/menu path now uses a lightweight renderer: the animated river and sparkle instances remain active, while combat-only particle-pool scans and effect/death-list processing are skipped until a battle is active. The normal render loop remains uncapped and follows the device display refresh.

The private Android build applies a guarded patch from `.github/scripts/patch-tamoura-mobile.mjs` to the checked-out upstream source before tests/build. It refuses to modify the source if expected upstream code has changed.

- Mobile render pixel ratio is capped at 1.0 to reduce GPU fragment load.
- Dynamic shadow-map rendering is disabled on touch/mobile devices; desktop shadows remain unchanged.
- Mobile renders directly without the desktop bloom post-processing chain, avoiding extra full-resolution render targets/passes.
- Battle rules, card stats, model quality, simulation cadence and balance are unchanged.
- Dense-battle hot path: target acquisition uses one ordered pass instead of allocating enemy/candidate arrays; collision processing rejects impossible pairs with an exact axis-aligned broad-phase check before the square root; the tick loop snapshots the starting entity count without cloning the array; projectile target lookups use one per-tick ID map.
- Steady-state allocations: the renderer reuses its entity lookup map; effect/death lists and simulation TTL lists compact in place; troop rings, flyer shadows, blast meshes and deploy flashes reuse immutable geometry. Profiling UI is opt-in with `?perf=1`, not active in normal play.
- These changes must pass the upstream suite and dense-battle regression tests before an APK is accepted.

These are code-level optimizations. The latest CI run passed the dense-battle regression test, but actual FPS, temperature, battery impact and hotspot connectivity still need comparison on physical phones during a quiet arena and a crowded battle.

CRForge reference (Apache-2.0): https://github.com/voonhous/crforge/tree/30aa3d558bb6448ee00484218a42ed0860178905. Its documented per-tick spatial buckets, targeting queries, and JMH benchmark methodology informed the investigation. CROWNFALL does not copy CRForge source or proprietary Clash Royale data; the current first pass uses independent, semantics-preserving TypeScript changes. A full spatial grid is deferred until candidate ordering and mid-tick movement can be proven equivalent.

Pipeline:
1. Checkout upstream `main` and record the exact commit SHA in the run log/release notes.
2. Install dependencies and run the upstream Vitest suite.
3. Install Capacitor 7 dependencies and build the Vite production bundle.
4. Wrap the bundle with Capacitor 7 for Android and inject the native `LocalRelayPlugin` plus Java-WebSocket 1.6.0.
5. Build and verify a debug APK with JDK 21 and Android SDK 35.
6. Publish the verified APK to the dedicated `apk-download` branch through the GitHub Contents API, avoiding the exhausted Actions artifact quota. The APK is replaced on each successful build.

## Acceptance checks still required

- GitHub Actions test and build steps pass.
- APK installs on the user's Android phone.
- First launch loads the arena without a blank screen.
- Solo battle can be played from start to result screen.
- Close/reopen preserves profile/deck state.
- Airplane mode test confirms the solo battle works offline.
- Two-device acceptance test remains outstanding: enable the first phone's hotspot, create a room, connect the second phone to that hotspot, enter one of the host's displayed private IPv4 addresses plus the room code, then verify both players can deploy cards, checksum sync stays clean, and disconnects are handled. A successful Android build alone does not prove radio-level connectivity.

Build trigger commit: `$(date -u +%Y-%m-%dT%H:%M:%SZ)`.


## LAN connection diagnostics update

- A WebSocket connection attempt now fails visibly after 10 seconds instead of leaving the lobby on an indefinite connecting state.
- After the socket opens, room creation/join must receive a relay response within 8 seconds; otherwise the lobby explains that the relay did not answer.
- The lobby distinguishes an unreachable host, a silent relay, an unknown room code, and a full room.
- Android logs include the host's discovered IPv4 addresses and incoming peer connections. These logs help separate IP/interface problems from room-protocol problems.

These timeouts improve failure detection and troubleshooting; they do not replace the required two-physical-phone hotspot test.
