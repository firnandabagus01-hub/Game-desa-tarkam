# TARKAM SORE — authored player faces and hairstyles

This project uses **pre-existing, hand-authored 3D mesh assets** for player faces and hair. No procedural head construction, primitive-based facial parts, runtime-generated hair, or AI-generated face geometry is used.

## Active source: Quaternius Ultimate Modular Characters

Official sources:
- Men: https://quaternius.com/packs/ultimatemodularcharacters.html
- Women: https://quaternius.com/packs/ultimatemodularwomen.html

License: CC0 1.0 Universal. Commercial use and redistribution are allowed; attribution is optional. The models are authored Quaternius assets, not output from a runtime character generator.

The selected files are stored in `assets/characters/quaternius/` with source and SHA-256 records. The source pack is modular: each character GLB contains separate skinned mesh nodes for the head, body, legs and feet. The head is a genuine mesh with face, eyes, eyebrows and hairstyle materials.

### Verified head variants

- Male/body group A: Casual Character, Hoodie Character, Punk, Business Man, Adventurer and Beach Character.
- Female/body group B: Animated Woman, Animated Woman alternate, Suit and Soldier.

The two body groups have different rest-pose signatures, so the game keeps their head variants in matching groups. Within each group, the 79-bone skeleton hierarchy and rest pose are identical. The head mesh uses only the relevant upper-body bones (Chest, Neck, Head, and in some variants the shoulders). At runtime the game swaps the original head Mesh and Skin resources and remaps Skin bind names to the player's existing skeleton. It does not create or reshape vertices.

## Runtime validation

Godot 4.4.1 runtime test passed:
- 10/10 authored head meshes loaded and replaced the base head.
- All Skin bind names resolved to the live player skeleton.
- Both body/rest-pose groups passed the head-skeleton compatibility check.
- All seven Pack 05 football action clips retargeted and restored the KinemIQ locomotion source.
- Dribble_01 continued looping beyond its original clip duration.
- The runtime log contained no unresolved animation tracks or stale named Skin binds.

Validation run:
https://github.com/firnandabagus01-hub/Game-desa-tarkam/actions/runs/51987679006

## Rejected candidates

Mint child/teen GLBs were inspected but are **not used**. They imported as static meshes without skeletons, so they cannot replace an animated player head safely. The earlier Universal Base Characters Standard archive was also inspected; its imported full-body and hair subset did not provide enough face variants for this task. No paid Source archive is used.

## Current limitations

The 10 mesh variants provide distinct face shapes and hair styles, but the source pack is stylized young-adult character art rather than a dedicated pack of child-specific faces. The game scales the selected bodies to its child/teen age groups. Visual review from front, side and back, facial seam inspection, and Android performance validation remain before calling the final look complete.
