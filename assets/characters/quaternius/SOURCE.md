# Quaternius authored character head meshes

Source creator: Quaternius
License: CC0 1.0 Universal (commercial use and redistribution allowed; attribution optional).

Official source packs:
- https://quaternius.com/packs/ultimatemodularcharacters.html
- https://quaternius.com/packs/ultimatemodularwomen.html

Public transport mirror used for the CI download:
- https://huggingface.co/datasets/alby31/gta

Three files were checked against an independent CC0 source inventory by SHA-256:
- Casual Character.glb
- Swat.glb
- Worker.glb

The game keeps only the selected full GLB sources. At runtime it reuses their original
authored Head mesh, Skin and materials; it does not create or deform face or hair geometry.
Head variants are grouped by matching skeleton rest-pose signatures before they are used.
