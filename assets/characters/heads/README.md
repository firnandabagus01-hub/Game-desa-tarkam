# Authored child and teen face sources

This folder is reserved for **real, pre-existing 3D mesh assets** used for TARKAM SORE player heads and hairstyles.

## Selection rules

- No procedural face, hair, head, or character generation.
- No runtime-generated geometry or primitive-based substitutes.
- Only downloadable mesh assets with a clear license and free commercial use.
- Head variants must be checked from front, side, and back before gameplay use.
- Preserve the source mesh and textures; do not paint a face onto a flat plane.
- Any head converted for the game must attach to the existing player head bone and pass Android performance checks.

## Candidate source models

All models below are static GLB meshes with embedded textures, published under CC0 1.0. They are not yet approved for gameplay integration; geometry, scale, face quality, and head extraction must pass inspection first.

| Candidate | Visible head / hair distinction | Source |
|---|---|---|
| Asian Boy | Black bowl haircut; young face | https://mint.gg/free-3d-models/asian-boy |
| Black Boy Character | Short curly black hair; young face | https://mint.gg/free-3d-models/black-boy-character |
| Indian Boy Character | Short black hair; smiling young face | https://mint.gg/free-3d-models/indian-boy-character |
| Young Boy Character | Short brown hair; lightly stylized young face | https://mint.gg/free-3d-models/young-boy-character |
| Teenage Boy Character | Side-swept brown hair; teen face | https://mint.gg/free-3d-models/teenage-boy-character |
| Teenage Girl Character | Distinct teen face and hairstyle | https://mint.gg/free-3d-models/teenage-girl-character |
| Teenage Boy Head | Separate head-and-neck bust; swept-back brown-gray hair | https://mint.gg/free-3d-models/teenage-boy-head |
| Teenage Girl Head | Separate head-and-neck bust; long straight center-parted brown hair | https://mint.gg/free-3d-models/teenage-girl-head |

## Source-generation disclosure

Mint states that these catalog meshes were generated with its AI 3D modeler from text or reference images and exported as standalone GLB files. They are **real mesh assets**, not runtime procedural geometry or primitive-based character construction, but they are not claimed to be hand-sculpted. No custom generation credits are used. If the project later adopts a strict hand-authored-only rule, these candidates must be replaced with explicitly hand-authored models.

## License

Mint states that these library models are CC0 1.0 Universal, including commercial use, modification, and redistribution without attribution. Custom Mint Modeler generations are excluded; no paid credits, subscriptions, trials, or billing are used. Source pages and license are checked before integration.

- CC0 deed: https://creativecommons.org/publicdomain/zero/1.0/
- Mint library: https://mint.gg/free-3d-models

## Current status

- `SOURCE_REVIEWED`: all six source pages and CC0 terms checked.
- `GODOT_IMPORT_VERIFIED`: all six GLBs imported in Godot 4.4.1; each has one mesh/surface and 18,680–19,974 triangles.
- The six source models are static and contain no skeleton or animation clips. They must be converted to head-and-hair-only meshes and mounted to the existing player's Head bone; they must not replace the animated full body.
- `GAMEPLAY_APPROVED`: not yet. Head extraction, alignment, visual inspection, and Android performance validation remain required.