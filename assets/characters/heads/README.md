# Authored child and teen face sources

This folder is reserved for **real, pre-existing 3D mesh assets** used for TARKAM SORE player heads and hairstyles.

## Selection rules

- No procedural face, hair, head, or character generation.
- No runtime-generated geometry or primitive-based substitutes.
- Only downloadable mesh assets with a clear license and free commercial use.
- Head variants must be checked from front, side, and back before gameplay use.
- Preserve the source mesh and textures; do not paint a face onto a flat plane.
- Any head converted for the game must attach to the existing player head bone and pass Android performance checks.

## Rejected first-pass sources

The earlier Mint GLBs were imported successfully but are **not used in gameplay**:

- Six child/teen full-body files are static one-mesh models with no skeleton.
- The two catalog entries labelled as teen heads also imported as single static meshes with full-character-height bounds (about 1.9 m), not isolated head meshes.
- Therefore they cannot safely replace only the animated player's head. They remain excluded from the game.

## Selected authored source: Quaternius Universal Base Characters

Official pack: https://quaternius.com/packs/universalbasecharacters

Download page: https://quaternius.itch.io/universal-base-characters

The free **Standard** pack is CC0 1.0, explicitly allows commercial use, and says no generative AI was used. It contains six rigged base characters across Superhero, Regular and Teen proportions (male and female), plus 20 mix-and-match hairstyles and customizable eye/skin colors. Average model complexity is about 13k triangles.

Only the free 122 MB Standard archive is used. The 600 MB Source archive is paid and is explicitly excluded. A byte-verified copy of the Standard archive is available at:

https://github.com/WaviestSun/atelier-packs/releases/download/packs-2/Universal-Base-Characters-Standard.zip

Expected SHA-256:
`fdbf1804c90dfc1ea03e992bff7da2dfd1a79318e13270a660180f9308455f40`

The archive is inspected in a temporary GitHub Actions runner. Only selected rigged character meshes and hairstyle assets that pass import, skeleton, material and performance checks may be added to the game. The original archive and temporary extracted files are removed after inspection.

## Source-generation disclosure

The selected Quaternius pack explicitly states that no generative AI was used. The game uses the supplied authored meshes and hair assets directly; it does not generate face or hair geometry at runtime.

## Additional head-shape source under inspection

The Standard Universal Base Characters archive contains two rigged full-body variants (Superhero male/female) and four separately rigged hairstyle/eyebrow meshes. That is useful for the 65-bone humanoid rig and initial hair options, but it does not provide enough face variants by itself.

For broader face/head variety, two additional official Quaternius CC0 packs are now being inspected:

- [Ultimate Modular Men Pack](https://quaternius.com/packs/ultimatemodularcharacters.html): 11 characters, each divided into four swappable models, with 24 animations.
- [Ultimate Modular Women Pack](https://quaternius.com/packs/ultimatemodularwomen.html): 10 characters, each divided into four swappable models, with 24 animations.

Creator download folders (free, public CC0):
- Men: https://drive.google.com/drive/folders/1USAAquX2JJWuA2m6zol0KUkFe3UkZ8zX
- Women: https://drive.google.com/drive/folders/1720N9IGyQHXYvtvZJzazhxtTTlz-y2Vf

These packs are candidates only until Godot confirms the head, hair, body and skeleton parts are separate and compatible. No paid source files or Patreon tiers are used.

## License

Quaternius Universal Base Characters is CC0 1.0 Universal. The free Standard archive is used; no paid Source archive, paid credits, subscriptions, trials, or billing are used.

- CC0 deed: https://creativecommons.org/publicdomain/zero/1.0/
- Mint library: https://mint.gg/free-3d-models

## Current status

- `MINT_CANDIDATES_REJECTED`: static full-body meshes; not used in the game.
- `QUATERNIUS_SOURCE_SELECTED`: CC0, no generative AI, six rigged models and 20 hairstyles.
- `GODOT_IMPORT_VERIFIED`: two full-body Standard variants and four rigged hairstyle/eyebrow assets imported successfully; additional 11 male and 10 female modular characters are under inspection.
- `GAMEPLAY_APPROVED`: not yet. Rig compatibility, head/hairstyle nodes, visual inspection, and Android performance validation remain required.