# Android APK Export — TARKAM SORE

## Target

- Android texture import uses ETC2/ASTC compression, required by Godot's Android export pipeline.

- Godot 4.4.1
- Android ARM64 (`arm64-v8a`)
- Offline debug APK
- Package ID: `com.palapa.tarkamsore`
- Development version: `0.1.3` (version code 4)
- No network permissions are requested.

## Automated build

The GitHub Actions workflow `.github/workflows/android-apk.yml` can be started manually or by changing `export_presets.cfg` on `main`.

1. Open the repository Actions page.
2. Select **TARKAM SORE Android APK**.
3. Start the workflow, or open its completed run.
4. Download the artifact named **TARKAM-SORE-Android-ARM64-debug**.
5. Extract the artifact and install `TARKAM-SORE-debug.apk` on an ARM64 Android device.

Before upload, the workflow verifies the APK signature and reads its Android package metadata. The workflow creates an ephemeral debug keystore. It is not a production/release signing identity and must not be used as a permanent release key.

## Important

A successful CI export proves that the APK was generated, not that touch controls, graphics, performance, heat, or match behavior have been validated on the Infinix device. Final device testing remains required before calling the game complete.
