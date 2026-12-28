# Soccer Mocap Pack 05 — Godot Retargeting Plan

Status: seven selected FBX clips passed the earlier Godot 4.4.1 import/retarget CI work. The private source pack remains outside the public repository; the manual Android export workflow now stages only the seven approved clips temporarily. Final APK packaging and Android visual acceptance remain pending.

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
6. If a required authored action clip is absent or fails validation, do not synthesize a procedural pose. Keep natural locomotion visible and report the action as visually unsupported until a valid authored clip is integrated.

## Import/runtime acceptance gates

- Import all seven FBX files with the project's pinned Godot 4.4.1 toolchain in CI; no PC workflow.
- Confirm each scene has exactly one intended source skeleton and a non-empty AnimationPlayer/library.
- Confirm every mapped source bone exists, has the expected parent chain, and has a usable rest transform.
- Confirm the target BoneMap is complete for the required humanoid bones. Record unmapped source bones rather than guessing.
- Play each clip on the source rig and inspect sampled source bone poses for non-finite transforms and zero-length/invalid scale.
- Exercise the actual RetargetModifier3D chain against the player rig in a headless scene test. Verify the target leg, pelvis, spine, and arms change from rest and return cleanly after playback.
- Add visual/manual acceptance for foot contact, planted-foot sliding, ball contact timing, knee direction, goalkeeper reach, and body scale. Headless success alone is not visual acceptance.
- Keep existing KinemIQ authored locomotion available as fallback until all gates pass. Do not use procedural bone offsets as a substitute for missing captured football actions.

## Godot API constraints

RetargetModifier3D transfers the parent Skeleton3D pose to child skeletons in model space relative to their different rest poses. With use_global_pose disabled, unmatched source parent transforms are ignored; with it enabled, bone lengths must match exactly and unmatched hierarchy can cause visual problems. Prefer model-space retargeting initially and only enable global-pose retargeting after measured evidence.

## Current status

The gameplay routing now selects the intended Pack 05 clip names through a separate Manny-to-player retarget chain while keeping KinemIQ as the locomotion source. The selected FBX source files are supplied only to authorized CI from the private intake repository; the Android export workflow stages the seven approved files under `assets/_ci_mocap_pack05` for the build and removes them from the runner after export. The raw source pack is never committed to the public game repository. The APK has not yet been rebuilt with this staging step, so do not claim packaged runtime availability until the final manual export and on-device review.


## Runtime source switching refinement

The current player implementation already places the visible target Skeleton3D beneath the KinemIQ source skeleton's RetargetModifier3D. Godot documents that a RetargetModifier3D writes the target pose during the parent skeleton update and overwrites the target's normal mapped pose. Therefore, do not create a second active retarget modifier that writes to the same target.

The safe runtime design is a single-writer source switch:
1. Preserve the current KinemIQ source scene, its AnimationPlayer, and the existing modifier as the known-good fallback.
2. Load the Soccer Manny source scene separately and validate its Skeleton3D and AnimationPlayer before changing anything.
3. Build a candidate humanoid mapping and verify every required profile bone, source bone name, source parent relationship, and target mapping. Do not rename bones in-place unless all affected Skin bindings have been detached and can be restored.
4. Prepare a Manny RetargetModifier3D with position disabled, rotation enabled, scale disabled, and use_global_pose disabled initially. Its SkeletonProfileHumanoid must map Manny source bone names to the profile's common bone names. BoneMap is the Godot resource intended for this mapping; setting a profile alone does not validate the hierarchy.
5. Switch ownership only after validation: deactivate the KinemIQ modifier, detach the target skeleton from its old modifier, attach it under the Manny modifier, preserve its global transform, and rebind every skinned mesh's skeleton NodePath. If any step fails, restore the target under the KinemIQ modifier and reactivate KinemIQ.
6. Reverse the same operation to switch back. Exactly one retarget modifier may own/write the visible target at a time.
7. Keep physics authoritative for actor translation and ball interaction. Do not apply FBX root translation to the gameplay actor.
8. Play selected clips only on the Manny AnimationPlayer while the Manny modifier owns the target. If the source is unavailable, keep natural locomotion and mark that action visually unsupported; do not generate procedural replacement poses.

## Important API detail

A SkeletonProfileHumanoid describes the common profile; a BoneMap maps each profile bone name to the actual source Skeleton3D bone name. The mapping and parent-child relationships must be validated independently. With use_global_pose disabled, unmapped source parent transforms are ignored, preferable initially for differently proportioned rigs. Do not enable global-pose retargeting merely to make a partial mapping appear to work.

## Blocked implementation inputs

The seven FBX source files are intentionally not tracked in the public repository. Authorized CI retrieves the private archive through `MOCAP_INTAKE_READ_TOKEN`, verifies the seven expected binary FBX entries, and stages them only for import/build. Never add placeholder FBX files, expose the private token, or publish the raw source pack as a standalone public repository asset.
