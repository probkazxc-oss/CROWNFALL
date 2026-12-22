# CROWNFALL Java client
This folder is the isolated Java + LibGDX Android implementation on branch `java-libgdx`.

## Current milestone
A minimal portrait Android application with a LibGDX greybox arena is the first rendering/toolchain smoke test. It is not a playable battle and does not include crforge or LAN multiplayer yet.

## Build
Requires JDK 17, Android SDK 36, and Gradle 8.13:
```bash
gradle :android:assembleDebug
```
GitHub Actions uploads the debug APK as `CROWNFALL-Java-Android-debug`.

## Next
1. Verify the APK build in CI and run it on a physical Android device.
2. Add a tested adapter spike for the upstream crforge core.
3. Implement offline battle rules and then host-authoritative LAN co-op.

See [the migration plan](../docs/JAVA_LIBGDX_MIGRATION.md).
