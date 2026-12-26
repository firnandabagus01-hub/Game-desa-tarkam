# TARKAM SORE — Animation Replacement Contract

Status: implementation specification; not a claim that replacement clips are already integrated.

## Non-negotiable runtime architecture

1. Character locomotion is driven by measured horizontal velocity and movement intent, not by a free-running sine wave.
2. Authored skeletal clips are the primary source of visible body motion. Procedural bone rotations must not be used as substitutes for football actions.
3. Physics owns the character root and the ball. In-place clips are preferred; root-motion clips must have root translation extracted or explicitly disabled to avoid double movement.
4. One animation state machine is authoritative for player, AI field players, and goalkeeper, with role-specific action availability.
5. Actions have explicit start, contact, follow-through, and recovery windows. Ball impulses are issued by gameplay at the authored contact marker, not inferred from an arbitrary visual pulse.
6. Every interruption (stun, tackle, possession loss, pause, match reset, scene exit) must release the action lock and restore the correct locomotion state.
7. Missing required clips are a validation failure. Never silently substitute a procedural pose and report the action as animated.

## Runtime state contract

| Gameplay state | Required authored clip(s) | Exit condition |
|---|---|---|
| Idle | Idle relaxed, optional idle look | movement intent or action |
| Walk | Walk forward; directional strafe/backward where supported | speed band change |
| Run | Run forward; directional movement where supported | speed band change |
| Sprint | Sprint forward | sprint released / stamina limit |
| Dribble | Dribble jog/run with alternating ball touches | possession lost or action |
| Turn | Left/right planted turn or pivot | facing aligned |
| Pass | Pass short/long, left/right foot if available | follow-through complete |
| Shot | Shot instep/volley/placed, left/right foot if available | follow-through complete |
| Tackle | Standing tackle and slide tackle | tackle recovery complete |
| Fall / Recover | Fall front/back/side and get-up variants | get-up complete |
| Header | Header jump and grounded header | contact + landing complete |
| Keeper | Set stance, shuffle, dive left/right, catch, parry, get-up | save recovery complete |
| Skill | Each skill has a semantically matching clip | skill recovery complete |

The initial CC0 Quaternius Universal Animation Library standard pack is a candidate source for general humanoid locomotion and body movement. Its official listing describes 120+ total library animations, while the free Standard subset is only a portion. The complete library must not be assumed free. Football-specific clips must be sourced separately or authored; a generic combat animation is not an acceptable replacement for a football pass/shot.

## Retarget/import gate

Before any clip is enabled in the game:
- Import the source GLB as an AnimationLibrary and inspect the actual clip names and durations.
- Create a humanoid BoneMap for the source and target skeletons.
- Validate pelvis, spine, head, upper/lower arms, upper/lower legs, feet and toes mapping.
- Compare bind pose, bone orientation, bone count, limb proportions and model forward axis.
- Test root-motion and in-place variants; keep physics movement authoritative.
- Inspect foot sliding, ground penetration, knee twisting, shoulder deformation and clipping on the target body.
- Keep the source license text beside imported assets and record exact source/version/hash.

## Automated regression requirements

- All required state-to-clip mappings resolve; missing required clips fail the test.
- Locomotion blend follows measured speed and sprint intent with hysteresis (no state flicker at thresholds).
- Action state cannot be overwritten by locomotion until its recovery/interrupt rule allows it.
- Pass/shot contact marker fires once, at the same normalized time used by gameplay impulse.
- Cancel/pause/reset during every action leaves no stuck animation or action lock.
- Keeper dive direction matches save target; get-up returns to set stance.
- No procedural action-pose fallback is invoked when a required clip is missing.

## Current known gap

The existing `man-slim.glb` contains only Walk and Run. It does not provide the complete football animation set above. Existing procedural action poses and idle breathing remain transitional until authored, compatible clips are imported and validated. The other body-variant paths must also be verified to exist before they are considered supported.

## Android visual gate

A successful headless test or APK export is not proof of animation quality. Test on the target Android device with gameplay footage covering idle-to-walk, acceleration, sprint, turn, dribble, pass, shot, tackle, fall/get-up, keeper save, pause/resume and match reset. Record frame pacing and inspect feet/ball contact at normal speed and slow playback.
