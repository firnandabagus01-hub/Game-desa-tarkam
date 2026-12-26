# TARKAM SORE — Asset Register

Semua aset harus gratis tanpa biaya atau billing. Jangan menyalin aset ke proyek sampai file aktual dan lisensinya diverifikasi.

| Asset | Source | License | Status | Notes |
|---|---|---|---|---|
| Indonesian Kampung Village GLB | https://mint.gg/free-3d-models/indonesian-kampung-village | CC0 1.0 (as stated by source) | Candidate only | 3.1 MB diorama; inspect whether useful as modular set dressing. |
| Kampung Low-Poly Kit Free Sample | https://reyhanfr.itch.io/kampung-low-poly-kit-free | Free commercial use (as stated by creator) | Candidate only | 6 props; preserve creator license/readme; do not buy full pack. |
| Base Bodies (12 humanoids) | https://vinish.dev/free-3d-models/base-bodies | CC BY 4.0 | Integration scaffold committed; GLBs not yet downloaded | 65-bone rig, separate eyes/teeth/brows/hair materials, 4 starter clips; four male variants are referenced by the loader. Required attribution is in the fetch script. |
| Animation Library (143 clips) | https://vinish.dev/free-3d-models/animation-library | CC BY 4.0 | Candidate only | Requires attribution; inspect each clip; no assumption of football-specific moves. |
| KinemIQ Free Game Animations | https://github.com/Kinemiq/free-game-animations | CC0 1.0 (as stated by repository) | Candidate only | Generic locomotion/reactions; not a substitute for football clips. |
| Free mocap pack 05: Soccer — Anderson Rohr | https://andersonrohr.gumroad.com/l/mocap_pack5 | Free commercial use; no attribution; no standalone redistribution | Candidate only | 21 FBX clips at 60 fps, including dribble, side-foot/power/penalty kicks, goalkeeper saves, defending and celebrations. Free checkout is $0+; obtain and inspect the actual archive before integration. |

## Football animation candidate — not yet integrated

Anderson Rohr's Soccer pack is the strongest currently identified football-specific motion source: 21 FBX clips at 60 fps. The creator states that personal and commercial use is free, attribution is not required, and standalone redistribution/repackaging is prohibited. Use only after obtaining the archive through the $0 checkout (never enter payment details or pay), verifying the bundled terms and file hashes, and testing the source skeleton against the game's KinemIQ 66-bone target. Keep only the imported/retargeted animation data needed inside the game; do not redistribute the original pack as a standalone download. No clip from this pack is currently committed or enabled in the game.

## Integration gate

For every imported asset, record:
- Exact downloaded filename and SHA-256.
- Exact license file/version bundled with the download.
- Creator attribution text, if required.
- Local project path and any modifications.
- Import test in Godot 4.4.1.
- Skeleton/animation compatibility and Android performance result.

## Current integration status\n\n- `scripts/tarkam/actors/player_visual.gd` now prefers the four skinned GLB base-body files when present and falls back to the old procedural figure only when the files are absent.\n- `scripts/tarkam/actors/animation_driver.gd` now sends movement speed to the visual and avoids interrupting action states with locomotion clips.\n- Run `bash tools/fetch_free_assets.sh` from the project root to fetch the referenced free GLBs and the optional Vinish animation archive. The animation archive is not yet retargeted; only clips embedded in each body GLB are currently selected automatically.\n- Do not consider the model milestone accepted until the GLBs are imported in Godot and inspected in the running Android game.\n\nA source page description is not a substitute for checking the downloaded archive. If a file requires payment, account upgrade, paid credits, or a trial that converts to billing, reject it.
