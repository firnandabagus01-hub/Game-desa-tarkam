# Soccer Mocap Pack 05 — Godot Retargeting Plan

Status: integration design; the seven selected FBX clips have not yet been imported into the project. Do not mark the mocap integration complete until the runtime importer test passes.

## Source clips selected

| Gameplay use | FBX clip |
| --- | --- |
| Dribble locomotion candidate | 01_Dribble_01_ue5.fbx |
| Alternate dribble candidate | 02_Dribble_02_ue5.fbx |
| Pass | 08_Side_Foot_Kick_ue5.fbx |
| Shot | 09_Power_Kick_ue5.fbx |
| Goalkeeper save / dive | 15_Goalkeeper_Save_01_ue5.fbx |
| Tackle / challenge | 18_Defending_01_ue5.fbx |
| Alternate defending | 19_Defending_02_ue5.fbx |

The inspected files are binary FBX and share an 80-bone Unreal Manny-style skeleton. Matching bone names alone does not prove retarget compatibility.

## Required architecture

1. Keep the existing KinemIQ locomotion source and target rig path intact as the fallback.
2. Load the Manny FBX scene as a separate source scene. Retain its source Skeleton3D and AnimationPlayer together; do not copy its animation tracks directly onto the KinemIQ/player skeleton.
3. Map the source skeleton to Godot's SkeletonProfileHumanoid/BoneMap using verified bone names and parent relationships. Candidate name correspondence:
   - Hips <- pelvis
   - Spine <- spine_01
   - Chest <- spine_02
   - UpperChest <- spine_03
   - Neck <- neck_01
   - Head <- head
   - LeftShoulder <- clavicle_l; RightShoulder <- clavicle_r
   - LeftUpperArm <- upperarm_l; LeftLowerArm <- lowerarm_l; LeftHand <- hand_l
   - RightUpperArm <- upperarm_r; RightLowerArm <- lowerarm_r; RightHand <- hand_r
   - LeftUpperLeg <- thigh_l; LeftLowerLeg <- calf_l; LeftFoot <- foot_l; LeftToes <- ball_l
   - RightUpperLeg <- thigh_r; RightLowerLeg <- calf_r; RightFoot <- foot_r; RightToes <- ball_r
4. Use a distinct RetargetModifier3D chain for the Manny source. Godot's modifier transfers parent-skeleton poses to child skeletons relative to their rests. Do not attach a second modifier to the existing KinemIQ chain without explicitly resolving ownership/order of the target skeleton.
5. Keep source root translation out of gameplay movement unless a separate root-motion design is implemented. Physics remains authoritative for player and ball positions.
6. Preserve existing procedural action posing as a fallback when a source clip is absent or fails validation.

## Import/runtime acceptance gates

- Import all seven FBX files with the project's pinned Godot 4.4.1 toolchain in CI; no PC workflow.
- Confirm each scene has exactly one intended source skeleton and a non-empty AnimationPlayer/library.
- Confirm every mapped source bone exists, has the expected parent chain, and has a usable rest transform.
- Confirm the target BoneMap is complete for the required humanoid bones. Record unmapped source bones rather than guessing.
- Play each clip on the source rig and inspect sampled source bone poses for non-finite transforms and zero-length/invalid scale.
- Exercise the actual RetargetModifier3D chain against the player rig in a headless scene test. Verify the target leg, pelvis, spine, and arms change from rest and return cleanly after playback.
- Add visual/manual acceptance for foot contact, planted-foot sliding, ball contact timing, knee direction, goalkeeper reach, and body scale. Headless success alone is not visual acceptance.
- Keep the existing KinemIQ locomotion and procedural action paths available until all gates pass.

## Godot API constraints

RetargetModifier3D transfers the parent Skeleton3D pose to child skeletons in model space relative to their different rest poses. With use_global_pose disabled, unmatched source parent transforms are ignored; with it enabled, bone lengths must match exactly and unmatched hierarchy can cause visual problems. Prefer model-space retargeting initially and only enable global-pose retargeting after measured evidence.

## Current status

The existing gameplay routing selects the intended action clip names, but those clips are not yet imported into the project's active AnimationPlayer. The existing KinemIQAnimationConverter is explicitly for tracks on the same source rig and must not be used as a cross-skeleton FBX converter. This document records the safe next implementation path; it is not evidence that the FBX animations are integrated.
