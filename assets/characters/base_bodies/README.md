# Character Base Bodies

## man-slim.glb

- Source: https://grab3d.com/models/characters/man-base-character/
- Asset: Man Base Mesh, rigged variant
- License: CC0 1.0
- License terms: public domain dedication; free for commercial use.
- Included animations: Walk, Run
- Rig: 24 joints
- Local file: man-slim.glb

The source model is a generic human base mesh. TARKAM SORE
integration and gameplay-specific modifications are maintained
separately in the project scripts.

This is currently the first imported body variant. Other body
variants and in-game visual validation are still pending.

## Verified appearance constraints

A direct GLB structure inspection on 2026-12-26 confirms that this file currently
contains one mesh primitive and one material named `Material_0`, with a
base-color texture atlas. It does not expose separate named skin, hair, shirt,
or shorts material slots.

The current runtime appearance code only recolors materials whose names identify
those semantic regions. Therefore, team-shirt and skin-tone tinting cannot be
assumed to work on this GLB; the single atlas needs a UV-aware material solution
or a replacement model with separately assigned materials. Do not tint the
whole material as a shortcut, because that would also recolor skin and other
parts of the body.

The model has one 24-joint skeleton and two imported clips (`walk`, `run`).
There is no imported idle or football-action clip. The in-game face details and
football action poses are procedural additions, not clips supplied by the GLB.
