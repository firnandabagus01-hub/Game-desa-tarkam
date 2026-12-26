# TARKAM SORE — Gameplay Behavior and Acceptance Audit

This document defines intended match behavior and separates code-level implementation from device-verified behavior. A passing export or headless run is not proof of correct touch feel or visual presentation on Android.

## Intended behavior

1. **Orientation and presentation** — Android launches in landscape. The match HUD stays inside the safe visible area, with no controls covering one another.
2. **Movement** — the joystick is relative to its own control area, has a dead zone, clamps diagonals, and maps consistently to the camera's ground-plane axes. Releasing the active finger immediately stops input.
3. **Action controls** — each visible button performs its named action once per press. Hold controls (sprint and pressure) stop on release. Player switching is available during both attack and defense. Contextual actions may change with possession, but their locations should remain predictable.
4. **Camera** — follows the selected player, keeps the ball reasonably visible, and never changes its anchor just because a different AI player approaches the ball. Camera movement is smoothed and bounded.
5. **Teams and positions** — a match starts with five distinct players per side in the selected formation. AI support and defensive roles preserve spacing; no player is allowed to drift beyond the pitch boundary.
6. **Ball and physics** — the ball is a 24 cm diameter sphere, collides with the ground, goal frame and players, and receives kicks only after a valid contact window. Players remain grounded and recover safely if physics sends them below the field.
7. **Animations** — locomotion changes between idle, walk, run and sprint without cumulative bone rotation. Football actions blend into and restore locomotion. A procedural idle is not equivalent to a dedicated authored idle clip.
8. **Match flow** — kickoff, throw-in, corner, goal kick, halftime, second half, pause, full-time and rematch each reset only the state they own.
9. **Village setting** — the match scene contains a readable rural pitch, goals, village houses, vegetation and sideline details without hiding the playable field.

## Current code audit

| Area | Code observation | Status |
|---|---|---|
| Landscape | project.godot sets handheld orientation to 0 (landscape). | Implemented; device launch still needs checking. |
| Joystick | Touch events are converted into joystick-local coordinates; regression test covers touch, drag and release. | Automated test exists; Android feel not verified. |
| Player switching | GANTI is visible in both possession modes and has a separate HUD position. | Implemented; touch test pending. |
| Camera | Focus is anchored to the selected player with a clamped, modest ball lead. | Implemented; visual framing not device-verified. |
| Ball contact | Ball collision mask includes player body layer 2; sphere radius is 0.12 m. | Implemented; contact tuning still needs play testing. |
| Player scale | Age scale is applied once at the visual root, not again to the imported GLB child. | Corrected; visual proportions still need inspection. |
| Pitch and teams | Five-player rosters, home positions and pitch clamping are present in the match controller. | Implemented in code; full match behavior needs play testing. |
| Animation | Imported body currently supplies Walk/Run; idle breathing and football action poses are procedural. | Partial; authored Idle/action clips and foot-contact quality remain open. |
| Fall recovery | AI fall timers and a below-pitch recovery guard exist. | Partial; black-screen/fall report cannot be closed without reproducing on Android. |
| Village backdrop | Environment builds houses, trees, garden/grass patches, warung, spectators and goals procedurally. | Implemented in code; visual quality needs device inspection. |
| Match flow | Restart and half-time state handling exists. | Needs scenario-by-scenario regression tests. |

## Verification rules

- **Source check:** confirms the intended code path exists.
- **Headless regression:** confirms parsing/runtime and the specific automated assertion.
- **APK export:** confirms Android packaging, not on-device behavior.
- **Android play test:** required to close touch, camera, visual, frame-rate, black-screen and animation issues.

Do not mark a visual or touch bug as fixed solely because Godot validation or APK export succeeds.
