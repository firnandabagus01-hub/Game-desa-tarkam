# Android APK Export — TARKAM SORE

## Target

- Godot 4.4.1
- Android ARM64 (`arm64-v8a`)
- Offline debug APK
- Package ID: `com.palapa.tarkamsore`
- Development version: `0.1.3` (version code 4)
- No network permissions are requested.

## Automated build

The GitHub Actions workflow `.github/workflows/android-apk.yml` supports manual dispatch. On the working branch `feat/realistic-player-textures-animation`, a push starts the export job only when the commit message contains `[android-build]`.

1. Open the repository Actions page.
2. Select **TARKAM SORE Android APK**.
3. Start the workflow, or open its completed run.
4. Download the artifact named **TARKAM-SORE-Android-ARM64-game-test**.
5. Extract the artifact and install `TARKAM-SORE-debug.apk` on an ARM64 Android device.

Before upload, the workflow verifies the APK signature and reads its Android package metadata. The workflow creates an ephemeral debug keystore. It is not a production/release signing identity and must not be used as a permanent release key.

## Device validation gate

A successful CI export proves that the APK was generated, not that touch controls, graphics, performance, heat, or match behavior have been validated on the Infinix device. The current branch-head APK must be tested on Android before the control work is marked complete or passing is expanded. Final device testing remains required before calling the game complete.
