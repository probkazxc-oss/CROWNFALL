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
3. Friend matches use a WebSocket relay started by `npm run play`. The current launcher starts a Node.js process on a computer. Two APKs alone cannot host this relay yet.
4. The upstream repository currently has no LICENSE file. Do not publish, redistribute, or merge upstream source into a public derivative until its author clarifies reuse permissions. The build workflow is retained in this private repository for technical evaluation only.
5. The upstream project is not an exact Supercell client and uses original low-poly art/audio.

## Android build experiment

Workflow: `.github/workflows/tamoura-android.yml`

Pipeline:
1. Checkout upstream `main` and record the exact commit SHA in the run log/release notes.
2. Install dependencies and run the upstream Vitest suite.
3. Build the Vite production bundle.
4. Wrap the bundle with Capacitor 7 for Android.
5. Build and verify a debug APK with JDK 21 and Android SDK 35.
6. Publish the APK as a prerelease asset in this private repository.

The workflow launcher is also registered on the repository default branch; the game prototype files on `main` are unchanged.

## Acceptance checks still required

- GitHub Actions test and build steps pass.
- APK installs on the user's Android phone.
- First launch loads the arena without a blank screen.
- Solo battle can be played from start to result screen.
- Close/reopen preserves profile/deck state.
- Airplane mode test confirms the solo battle works offline.
- LAN mode is not considered complete until the relay is hosted by one Android device or replaced by a peer-to-peer transport.
