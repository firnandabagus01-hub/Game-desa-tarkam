# Implementation Status — TARKAM SORE

This document tracks code integration separately from final runtime verification.

## Integrated in the repository

### Application and menus
- Main scene starts with the TARKAM SORE menu.
- Offline team data is saved under the Godot user data directory.
- Team name, home/away colors, one of six offline emblem choices, and three five-a-side formations can be customized.
- The five-player roster supports editing player name, age group, position, jersey number, skin tone, and hairstyle.
- Match setup includes half duration and difficulty selection.

### Match
- Five-a-side setup: one goalkeeper and four outfield players per team, with three selectable team formations.
- Smoothed third-person camera follows the selected player at a tightened 10.5 m baseline, with a small bounded focus lead toward the ball; zoom/orbit remains user-adjustable.
- Virtual joystick, sprint, pass, shoot, tackle, skill action, and player switching.
- Android game is configured for landscape play; main menu navigation typography, match HUD, and touch controls still adapt to viewport dimensions.
- Ball rigid-body physics and close-control dribbling force.
- Goal detection, throw-ins, corner kicks, goal kicks, and kick-off with a timed restart setup, assigned restart team, nearest taker, and paused match clock. Throw-ins use the authored overhand-throw motion; corners use the authored side-foot kick aimed diagonally into the pitch; goal kicks use the authored power-kick motion aimed forward. For all three delivery restarts, the ball remains frozen and the match clock paused until the action contact marker, then releases for either team. Corner takers face diagonally inward, while goal-kick takers face the attacking direction.
- Match clock, two halves, halftime continuation, pause/resume, winner/draw/loss result screen with personal shots/passes/tackles/skills statistics, and rematch.

### Players and animation
- Runtime uses the existing Quaternius rigged adult bodies plus four CC0 Grab3D youth bodies staged during CI/manual export. Grab3D's 24-bone rigs are mapped to the KinemIQ Humanoid profile. `man-slim.glb` remains a legacy/reference asset with Walk/Run clips, not the active roster's sole body source. KinemIQ Idle/Walk/Run/Sprint/Fall/GetUp clips are retargeted to supported rigs.
- Child, teen, and adult height scaling.
- Four selectable skin tones and three hairstyle silhouettes are saved per player and applied to the procedural/Quaternius appearance path. Grab3D youth models preserve their original face, hair, and clothing textures; team identity is shown with front/back color badges.
- Name and jersey metadata from the saved roster.
- Procedural locomotion, acceleration, turning, and action poses for pass, shot, tackle, and skills.
- Tackle action has a cooldown; hit opponents enter a temporary fall state and play a recovery pose before returning to AI movement.
- Nine skill entries: Step Over, Body Feint, Roulette, Elastico, Rainbow Flick, Heel Flick, Nutmeg, Bicycle Kick, and Power Shot.
- All nine skill entries now have distinct procedural body/footwork arcs rather than the earlier grouped poses. The live animation driver now dispatches the selected skill variant and normalized action progress to the matching pose; the regression exercises this real driver path and verifies all nine poses remain distinct. Skills trigger color-coded expanding glow bursts and their ball impulse is queued from the same action-timeline contact marker, then applied on the physics tick; a dedicated regression passes. These poses are still procedural, not nine authored football mocap clips.
- Original procedural offline sound cues for whistle, kick, tackle, goal, skill, corner, goal-kick, and throw-in actions.
- An original eight-second generated menu theme loops while the main menu is open, stops when a match starts, and resumes when returning to the menu.
- A quiet, generated village crowd ambience loop plays during matches and stops when returning to the main menu.
- Master audio volume is adjustable from settings and saved locally for future sessions.

### World and AI
- Indonesian village environment with a five-a-side pitch, goals, houses, warung, coconut trees, spectators, and late-afternoon lighting.
- Physical collision surface under the pitch.
- Teammate positioning, opponent pursuit, goalkeeper lateral tracking, and a basic close-range save/clearance behavior.
- User-controlled passing prioritizes an available forward teammate and avoids blindly passing to the nearest player.

## Latest gameplay integration work

- The controlled home player is registered as the fifth home-team roster member; appearance assignment avoids adding the same actor twice.
- Returning to the main menu preserves the five-player home roster.
- Both AI teams have per-player kick cooldowns and can attempt shots toward the opposing goal when close to a slow ball.
- Non-chasing outfield AI players from both teams adjust their support positions relative to the ball.
- After a goal, both formations are restored, velocities and AI cooldowns are cleared, and the next kickoff is awarded to the team that conceded.
- Side-line exits become throw-ins; goal-line exits distinguish corners from goal kicks using last-touch ownership.

## AI possession and restart improvements

- AI ball carriers can choose a forward teammate in a usable passing lane or attempt a shot toward the opposing goal. During aerial deliveries, AI chasers now converge on a gravity-and-drag landing estimate rather than chasing the ball's elevated current position; supporting runners spread around that landing zone to contest the loose second ball. Ground-ball pursuit keeps its existing short-lead behavior. A dedicated regression covers grounded, rising, descending, and prediction-horizon cases.
- Last-touch ownership is tracked for controlled-player shots, passes, tackles, AI kicks, and goalkeeper clearances.
- Throw-in, corner, and goal-kick awards are derived from last-touch ownership.
- Restarts freeze the ball and hold player movement during a short countdown; the nearest eligible player on the awarded team is positioned as the taker. Throw-in takers face into the pitch and release the ball from the authored overhand-throw action marker; corner and goal-kick takers use authored foot-kick actions with team-symmetric home-player and away-AI contact routing. The animation driver keeps THROW_IN in its one-shot action-active/progress state so the authored throw clip is not restarted during its contact window.
- The match clock pauses during restart setup and resumes after the restart; second-half kickoff is awarded to the opposite team.

## Defensive AI and goalkeeper response

- Outfield AI can mark nearby opposing players when play enters its own half, and returns to supporting lanes when defending pressure is lower.
- Goalkeepers respond to nearby dangerous balls with lateral dive movement and the approved Pack05 `Goalkeeper_Save_01` action clip when the private pack is staged for export. Save contact is synchronized to the action marker and ball deflection is applied on the physics tick.
- Keeper catch now secures a slow, nearby ball into a held kinematic state at the keeper's hands, blocks conflicting player/AI ball actions while held, and automatically distributes it after a short hold toward a usable teammate or the attacking direction. Restart/reset paths clear possession. Low keeper catches retain the existing approved `Goalkeeper_Save_01` / `GetUp` path. High shots now select the authored KinemIQ `Block - left high` or `Block - right high` GLB according to the incoming shot side in the keeper's local frame; the save-contact marker still drives ball deflection, followed by the existing GetUp recovery. These are high-block motion bases adapted to the keeper, not goalkeeper-specific mocap. Both assets are CC BY 3.0 and require attribution: `Open Motion Project by ACCAD / The Ohio State University` (https://kinemiq.app/animations/block-left-high/ and https://kinemiq.app/animations/block-right-high/). Four-variant retarget regression passes for the four selected youth body variants; Android visual review remains outstanding.
- KinemIQ CC0 `Walk - backwards 2`, `Walk - backwards left`, and `Walk - backwards right` GLBs are loaded through the same native GLB-to-Humanoid retarget path as the goalkeeper throw. Straight reverse walking selects the dedicated straight clip; diagonal reverse movement selects the matching left/right cycle. A targeted regression checks all three source clips, loop playback, leg-pose transfer to the player skeleton, and restoration of the original rig. Backward running now uses the dedicated `run_backwards.glb` through the native GLB Humanoid retarget path, with run/sprint cadence and speed scaling preserved. A targeted regression verifies the installed clip is actually played and its skeletal motion reaches the visible player. The KinemIQ Run Backwards source is CC BY 3.0 and requires attribution: `Open Motion Project by ACCAD / The Ohio State University` (https://kinemiq.app/animations/run-backwards/).

- Keeper distribution plays the native KinemIQ `Action_-_overhand_throw` GLB by LENOX IT (CC0 1.0; https://kinemiq.app/animations/action-overhand-throw-c11/) through a dedicated Humanoid `RetargetModifier3D` path. The ball remains anchored to the keeper's hands until the throw animation's release marker, then the distribution impulse is applied on that marker; the unrelated outfield foot-kick clip is never used. CI checks the GLB source skeleton, full-body tracks, target-rig retarget, and synchronized ball release.
- Set-piece restarts now include team assignment, taker positioning, countdown, and clock handling; dedicated throw-in hand animation and advanced referee choreography remain future work.

## Validation results

- **Passed:** Godot 4.4.1 project import and script parsing through GitHub Actions.
- **Passed:** Main scene headless runtime launch for 120 frames with no script-load/runtime errors.

## Not yet verified

- Runtime launch and touch interaction on the target Infinix Android device.
- Visual review of Quaternius and Grab3D rigged models on the target Android device, including face/hair preservation, team badges, proportions, skin tone/hairstyle on the procedural path, and full clothing recoloring for Grab3D.
- Actual touch layout across the device's aspect ratio and safe areas (responsive layout is implemented but still needs device review).
- Performance, thermal behavior, memory use, and stable frame rate.
- Ball collision, goal/restart edge cases, and AI behavior during a full match.
- Generated village crowd ambience, match sound effects, and the original looping menu theme are integrated; actual speaker quality and balance still require review on the target Android device.
- `man-slim.glb` remains a tracked legacy/reference humanoid. Four approved Grab3D youth variants are staged only during CI/manual export and pass 24-bone mapping, skinned-mesh, and KinemIQ clip-playback checks. The stricter target-bone motion check also passes on the representative teen-character rig. Android visual review and full team-color clothing recoloring remain open. The KinemIQ `Idle_relaxed` clip now loops at reduced speed on the target rig with the existing breathing overlay; the dedicated regression confirms actual spine/arm pose changes on the Quaternius target. The representative Grab3D teen-character target also passes the actual run-pose transfer, looping skeletal-idle, skinned-mesh, team-badge, and post-retarget lateral-modifier acceptance checks. A small front/back team-color badge overlay distinguishes the youth models without recoloring their original face, hair, or clothing textures; its targeted CI color assertion passes.
- **Riwayat build lama:** Android ARM64 debug APK version 0.1.3 (version code 4) pernah diekspor sebelum rangkaian perbaikan audit terbaru. Artefak lama itu bukan kandidat build terkini dan tidak boleh dipakai untuk menyatakan bug terbaru sudah selesai.

## Final verification policy

Do not mark the game complete based only on source changes or a successful GitHub commit. Godot headless validation on commit `1019d82` passed import/parse, scene setup, geometry, roster, HUD, lifecycle, joystick, and fall-recovery contracts. No APK has been generated from this current audit series; Android export remains manual and intentionally deferred. Final completion still requires an on-device review of touch controls, visuals, performance, and a full match.


## Audit temuan 2026-12-26

- Dokumentasi README sebelumnya salah menyebut loader sebagai rig 65-bone dengan klip Idle/Walk/Run; aset GLB yang benar-benar terlacak memiliki 24 joint dan hanya Walk/Run. README sudah dikoreksi agar tidak melebih-lebihkan kemampuan.
- README sebelumnya memuat karakter literal `\\n` sehingga bagian panduan aset tampil sebagai satu baris panjang; struktur Markdown sudah diperbaiki.
- Status implementasi karakter pada dokumen ini diperbarui agar membedakan satu GLB yang tersedia dari varian dan animasi yang belum selesai.
- CI yang sukses hanya membuktikan import, parse skrip, headless launch, dan ekspor APK debug; bukan pengujian visual, kontrol sentuh, atau performa perangkat.

- Shader atlas sekarang memakai mask warna/luminansi untuk mewarnai kain abu-abu tingkat terang-menengah dengan warna tim dan area kulit hangat dengan skin tone roster. Rambut cokelat dan celana gelap dibiarkan memakai tekstur sumber. Ini pendekatan heuristik berbasis atlas, bukan pemisahan material fisik; hasil visual akhir tetap menunggu pemeriksaan pada perangkat Android.
- Bentuk daun pohon pada ilustrasi menu diperbaiki dengan offset tegak lurus agar poligon tidak saling menyilang dan gagal ditriangulasi.


## Perbaikan jalur animasi AI — 2026-12-26

- Audit menemukan bahwa AI mengirim kecepatan langsung ke `BodyVisual`, tetapi `AnimationDriver` pada aktor yang sama kemudian menimpa nilai itu menggunakan kecepatan internal yang tidak pernah diperbarui (tetap nol). Akibatnya pemain AI dapat kembali ke pose diam setelah aksi selesai meskipun masih bergerak.
- Jalur AI kini mengirim kecepatan, status dekat bola, dan status sprint ke `AnimationDriver.set_motion_from_speed()`, sehingga locomotion dan animasi aksi memakai satu pengendali yang konsisten.
- Perubahan ini memperbaiki integrasi state animasi di kode aktif; hasil visual tetap perlu diverifikasi melalui runtime dan perangkat Android.


## Idle humanoid — diperbarui 2026-12-27

- Sumber KinemIQ `Idle_relaxed` kini diputar berulang pada kecepatan 0.52 saat pemain berhenti; klip tersebut diretarget ke skeleton Quaternius dan Grab3D.
- Overlay breathing/sway akar yang sangat halus tetap aktif sebagai pelengkap, bukan pengganti animasi skeletal.
- Regression test membuktikan perubahan pose spine/arm pada Quaternius dan pose idle pada rig Grab3D perwakilan. Orientasi, kontak kaki, dan kualitas visual tetap perlu ditinjau pada runtime Android.


## Fase animasi oper dan tembak — 2026-12-26

- Pose oper dan tembak GLB kini memakai kurva waktu terpisah untuk ancang-ancang, ayunan/kontak, dan follow-through, bukan satu pulsa simetris.
- Kaki tumpu diberi offset kecil selama fase serang untuk membantu membedakan peran kaki tumpu dan kaki penendang. Ini belum merupakan foot IK atau deteksi kontak bola berbasis animasi.
- Besar sudut dan hasil visual tetap perlu ditinjau di perangkat Android; validasi headless hanya memeriksa integritas skrip dan runtime dasar.


## Stabilitas pose tulang saat aksi — 2026-12-26

- Pose aksi humanoid sekarang menyimpan rotasi dasar tulang saat aksi dimulai, menerapkan offset dari pose dasar tersebut, lalu memulihkan pose dasar saat aksi selesai.
- Perubahan mencegah offset rotasi tendangan/aksi terakumulasi dari frame ke frame ketika klip GLB sedang dijeda pada pose Idle.
- Tetap perlu pemeriksaan visual Android; validasi headless tidak dapat menilai kontak kaki-bola atau kualitas pose.


## Regression test animasi humanoid — 2026-12-26

- Ditambahkan tes otomatis untuk memastikan rotasi tulang kembali ke pose dasar setelah aksi berakhir dan kurva fase tendangan memiliki titik awal/akhir nol serta puncak yang benar.
- Workflow Godot menjalankan tes ini setelah tes SaveManager. Hasil tes pada commit baru menunggu CI.


## Sinkronisasi kontak bola dan tendangan — 2026-12-26

- Puncak pose kontak kaki pada animasi umpan dan tembakan kini diposisikan sesuai rasio waktu tunda impuls bola terhadap durasi aksi (umpan sekitar 0,43; tembakan sekitar 0,40).
- Kurva kontak memakai fase naik dan follow-through terpisah agar posisi kontak tidak terlambat dari pelepasan impuls.
- Tes regresi memeriksa kedua puncak kontak tersebut. Ini validasi matematis kurva, bukan bukti visual tendangan di perangkat Android.


## Perbaikan pencocokan nama tulang — 2026-12-26

- Tes regresi awal menemukan bahwa nama tulang GLB yang memakai huruf kapital tidak cocok dengan fragmen nama tulang aksi yang dinormalisasi ke huruf kecil.
- Pencocokan nama tulang kini menormalisasi kedua sisi (huruf kecil, spasi, dan garis bawah) sebelum membandingkan. Ini memperbaiki jalur penerapan pose aksi dan mencegah tes bone-pose lolos palsu.
- Build Godot sebelumnya gagal pada tes animasi, bukan pada impor atau parsing proyek; perbaikan ini sedang divalidasi ulang di CI.


## Validasi CI animasi dan APK — 2026-12-26

- Godot headless validation berhasil pada PR merge commit yang memuat perbaikan pencocokan tulang dan tes regresi animasi. Log mengonfirmasi tes pose tulang dan kurva tendangan lulus.
- Android ARM64 debug APK berhasil diekspor dan tanda tangan debug diverifikasi dengan skema APK v1, v2, dan v3.
- Artefak CI: `TARKAM-SORE-Android-ARM64-debug`, APK `com.palapa.tarkamsore`, versionName `0.1.3`, versionCode `4`. Ini build debug, bukan rilis produksi.
- Artefak berasal dari workflow PR #1 (merge commit yang diuji), bukan hasil uji visual perangkat. Instalasi dan pengamatan di HP masih menjadi validasi manual berikutnya.


## Audit sistem menyeluruh — 2026-12-26

- Peta 22 sistem game dan kontrak penerimaannya: `docs/SYSTEM_ARCHITECTURE_AND_AUDIT.md`.
- Pertandingan aktif memakai `main.gd` + `MatchFlowController`; modul `MatchManager` dan `MatchRules` terpisah belum menjadi sumber kebenaran runtime. Dokumentasi lama yang menyebut arena belum terpasang sudah dikoreksi.
- Memperbaiki posisi pemain kelima yang sebelumnya ditimpa spawn tetap sehingga formasi tersimpan tidak dihormati saat mulai pertandingan.
- Babak kedua kini menukar sisi dan arah serang. Tembakan, operan, clearance, AI, kiper, restart, dan penentuan gol mengikuti arah serang aktif.
- Menambahkan reset state pemain, skill, animasi, fall/recover, cooldown AI/kiper/tekel, dan kontak bola tertunda saat kick-off, rematch, serta kembali ke menu.
- Validasi roster sekarang memastikan 5 pemain, nomor punggung unik, dan tepat satu kiper; posisi GK dipetakan ke slot penjaga gawang meski urutan roster diubah. Peran DF/MF/FW juga memengaruhi kedalaman dukungan dan jarak marking AI.
- Menambahkan tombol kembali ke menu dari panel pause dan membersihkan timer/bola/panel ketika keluar dari pertandingan.
- Kamera mengikuti pemain terpilih dengan lead bola terbatas; tabrakan bola dengan layer pemain diaktifkan.
- Bola disesuaikan ke diameter 22 cm/massa 0,43 kg, diberi gesekan dan pantulan ringan serta continuous collision detection. Last-touch sekarang juga diperbarui dari kontak fisik bola dengan pemain, bukan hanya dari tendangan.
- Shader atlas humanoid sekarang mewarnai kain, kulit, dan tint rambut yang terdeteksi; geometri/model rambut GLB tetap belum memiliki varian bentuk.
- Workflow ekspor Android sekarang manual saja selama fase perbaikan bug. Perubahan kode tidak otomatis membangun APK.
- Tes headless mencakup save manager, animasi dan reset state skill, match flow, joystick, import proyek, dan peluncuran scene. Tes ini tidak menggantikan pengujian sentuhan, visual, FPS, suhu, atau black-screen pada perangkat Android.

- Godot Validation pada commit `0537746` berhasil: import/parse, peluncuran scene, SaveManager, animasi/skill reset, match flow, setup roster/keeper, formasi, last-touch, AI chaser spacing/kick/pass, HUD, Android pause/back, transisi/tutor, geometri gol, pemulihan pemain, dan joystick lulus.

- Menambahkan halaman **CARA BERMAIN** pada menu utama yang menjelaskan joystick/kamera, serang, bertahan, sprint, aturan, dan jeda.

- Menambahkan overlay transisi persiapan pertandingan dengan spinner dan fade sebelum kick-off. Ini transisi visual; arena masih dibuat saat startup, bukan proses loading aset asinkron.

- Menangani lifecycle Android: kehilangan fokus/app pause membersihkan joystick, sprint/press dan gesture kamera lalu menjeda laga; tombol Back/ESC menjeda atau melanjutkan pertandingan.

- AI tidak lagi mengirim rekan home mengejar bola yang sedang dikuasai pemain terkendali pada jarak dekat; rekan lain kembali ke jalur dukungan. Tes scene membuktikan suppression tersebut dan satu chaser home saat bertahan.

- Tes AI tambahan memastikan satu chaser defensif, rekan tidak mengejar bola ketika pemain terkendali sudah dekat dengan bola, dan AI chaser dapat menendang bola ketika memiliki ruang.

- Perbaikan AI tambahan: filter penerima umpan tidak lagi menolak pemain yang berdiri tepat di tinggi permukaan lapangan karena selisih floating-point. Tes deterministik kini memverifikasi tendangan, tembakan, dan umpan ke rekan di depan saat ada tekanan lawan.

- Tes scene tambahan memastikan tombol pergantian pemain memilih rekan outfield valid dan tidak memilih kiper.


- Validasi Godot run `51904203804` (#315) berhasil pada 26 Desember 2026; seluruh langkah CI lulus, termasuk pergantian pemain, skenario save kiper home/away, AI, match flow, geometri, HUD, dan joystick.
- Kebocoran `AudioStreamWAV`/`AudioStreamPlaybackWAV` telah hilang setelah audio sintetis dinonaktifkan khusus pada DisplayServer `headless` dan stream dihentikan/dilepas saat AudioManager keluar dari tree. Audio tetap aktif pada runtime normal Android/desktop.
- Impor `man-slim.glb` kini diverifikasi melalui Xvfb + software OpenGL Compatibility; error `texture_2d_get` dari dummy renderer tidak muncul lagi. CI masih mencatat error inisialisasi `VK_KHR_surface` dari backend Vulkan yang tidak tersedia di runner, sementara renderer OpenGL berhasil aktif dan impor selesai. Ini diagnostik lingkungan CI, bukan kegagalan parse/import GLB.
- Uji visual pada GPU/perangkat Android tetap belum dilakukan; lolosnya impor software OpenGL tidak membuktikan kualitas tekstur, material, atau performa pada Infinix.

- Tes deterministik tambahan memicu tembakan ke kedua gawang, memverifikasi kiper mengalihkan bola menjauh dari gawang dan memperbarui last-touch ke tim yang benar. Penyelamatan masih prosedural melalui perubahan kecepatan bola, bukan tangkapan/defleksi berbasis kontak fisik.


## Isolasi animasi tendangan dan artikulasi kaki — 2026-12-26

- Saat aksi sepak bola dimulai, klip locomotion GLB Walk/Run kini dijeda pada frame berjalan terakhir agar gerakan langkah tidak terus berulang di bawah pose tendangan.
- Saat aksi selesai, AnimationDriver kembali mengirim status locomotion; klip berjalan dilanjutkan sesuai kecepatan pemain.
- Pose oper/tembak kini juga mengartikulasikan rantai kaki lengkap pada model yang tersedia: paha, lutut (LeftLeg/RightLeg), pergelangan (LeftFoot/RightFoot), dan jari kaki kanan (RightToeBase). Kaki tumpu mendapat fleksi ringan.
- Tes regresi memeriksa artikulasi seluruh rantai kaki saat kontak tembakan dan pemulihan pose dasar setelah aksi. Ini membuktikan jalur matematis tulang, bukan penilaian visual atau orientasi anatomi final pada Android.
- Sudut sumbu tulang GLB masih harus ditinjau melalui tampilan runtime Android; perubahan ini memakai sumbu lokal X yang sama dengan pose paha yang sudah ada.

## Latest progress — 2026-12-27

Development continues on branch feat/player-motion-and-head-integration, based on feat/authored-player-heads so the existing Quaternius heads, KinemIQ retargeting, and prior gameplay work are retained. No PR has been merged and no APK has been generated.

### Player movement work in progress

- Controlled-player movement now uses smoother horizontal acceleration, stronger braking, explicit reversal response, and a lower speed cap while carrying the ball. Camera-relative controls and pressure assistance remain intact.
- AI movement now uses smoother acceleration/deceleration, stronger reversal response, improved turning, and a chase sprint for the selected ball chaser at longer distances.
- AnimationDriver now passes measured horizontal velocity, facing direction, sprint intent, and possession state to the visual layer. Possession selects the authored dribble loop ahead of generic sprint when the player is carrying the ball.
- Rigged and procedural visuals receive a counter-lean while turning; stride cadence and amplitude respond to sprint/dribble context. A post-retarget `SkeletonModifier3D` now applies mirrored left/right lateral offsets to the legs, arms, and spine after the KinemIQ retarget pass. Both direction-context and actual mirrored bone-pose regressions pass.
- Latest targeted workflow 52000020066 passed; Grab3D youth retarget workflow 52000020171 passed: project import/script parsing, possession locomotion, turning context, walk/run hysteresis, acceleration, braking, reversal, and contact synchronization across controlled-player pass/tackle, AI shot/tackle, and goalkeeper dive/save.
- Player pass, through/lofted pass, clearance, and charged shot use one-shot action-timeline contact events. AI kicks, AI tackles, goalkeeper saves, and controlled-player tackles now use the same event-driven path. Ball impulses and opponent knockback are applied on the physics tick after the marker, with a short timer fallback if the marker cannot arrive.
- Contact markers are currently timed points on the AnimationDriver action timeline, not authored keyframes embedded in the source clips. They are synchronized and regression-tested, but can still be refined against actual clip poses.

### Original child/teen head separation

- The earlier head-weight report was extended into a non-destructive extraction stage. It creates separate candidate GLBs at three weight thresholds for the five already-approved CC0 child/teen models; the source meshes are never modified.
- Successful extraction artifact: grab3d-original-head-candidates from workflow run 51992483968.
- Front/back Workbench previews confirm that all five high-threshold candidates visually preserve the original face and hair. Four practical models (teen-character, teen-girl, hoodie-teen, child) are selected for soccer gameplay; the kid-in-snowsuit candidate is excluded from runtime because its hat and bulky winter collar do not suit an on-field kit.
- Topology analysis still reports many disconnected components and boundary groups. The visual result is intact, but this is not a clean single-shell head mesh.
- The original full models use 24-bone rigs and include built-in walk/run clips. `TarkamPlayerVisual` now has a 24-bone Grab3D target mapping and full-body variants; the main team setup assigns approved teen/child models to outfield AI players while preserving the original face/hair. The APK workflow stages only these four CC0 GLBs for the build and removes the temporary source folder afterward.
- The Grab3D diagnostic identified the imported spine/neck names as `Spine01`, `Spine02`, and lowercase `neck`; the target map now translates these to the Humanoid profile names. The first five-model acceptance run passed 24-bone mapping, skinned-mesh preservation, and KinemIQ clip playback for all five candidates. A stricter follow-up also confirmed that the target skeleton's actual bone pose changes under the retargeted run clip on the representative teen-character rig. Four models are selected for runtime; the winter-suit model is excluded. The CI retarget path is validated; on-device visual review remains open.
- Grab3D clothing keeps its original colors and textures; a small team-color chest/back badge overlay is used for home/away distinction and passes its color assertion. Full clothing recoloring is still open. The controlled player remains on the existing Quaternius model until a later design decision.

### Football animation packaging

- The seven previously approved Soccer Mocap Pack 05 clips remain sourced from the private intake repository and are not committed as a public standalone pack.
- The manual-only Android export workflow stages the seven approved FBX clips in a temporary build directory using the read-only MOCAP_INTAKE_READ_TOKEN, plus the four approved CC0 youth GLBs. It removes the private source archive and temporary source folders after export.
- A dedicated goalkeeper overarm throw candidate was identified in Cosindra MotionSmith: 86 frames at 30 fps, GLB export for Godot, and stated free commercial use without attribution. Its download requires a free account; the asset has not been downloaded, inspected, retargeted, or integrated, so it is not yet an approved runtime clip. Do not add account credentials or paid credits to CI.
- Keeper catch/hold/distribution/reset behavior and the authored GetUp recovery are implemented and covered by regression tests. The keeper now also settles in place while holding the frozen ball; this change passes both current GitHub Actions workflows. The distribution is currently a physical impulse with no dedicated throw animation until an approved clip is imported and retarget-validated.
- This prepares the final package path but does not mean a new APK has been built. APK export remains deferred.

### Remaining work

1. Review the four selected youth models on the target Android device for orientation, proportions, face/hair appearance, and movement quality. Headless CI has now validated the 24-bone retarget and actual target-pose change.
2. Head preview review is complete. The extracted head candidates have fragmented topology, so do not integrate a head-only cut; use the full original Grab3D models to preserve face and hair.
3. Finish the remaining movement/action gaps: true planted-foot turns/strafe; Android visual review of backward locomotion and directional keeper parries; dedicated football-specific keeper parry mocap remains a possible future refinement. Straight and diagonal backward walking plus dedicated backward running are now integrated through the KinemIQ humanoid retarget path and covered by the backward-locomotion regression. Keeper catch/hold/distribution/reset and the authored GetUp recovery are implemented and regression-tested. The KinemIQ skeletal idle now plays instead of freezing the first walk frame, and its target-pose regression passes on Quaternius and the representative Grab3D rig. The lateral pose modifier also passes on both the Quaternius and Grab3D acceptance paths; only the target Android visual review remains for these youth models. The new lateral footwork offsets are not full inverse-kinematics foot locking. The nine skills have distinct procedural pose arcs and physics-synchronized ball contact, but replacing them with dedicated football mocap remains open. Do not fake missing actions with generic combat poses.
4. Validate the final packaged animations and character visuals on the target Android device. Headless CI does not establish foot planting, ball contact, visual quality, frame pacing, or device performance.

Previously passed PACK05, KinemIQ, Godot import/runtime, source-license, and joystick checks are not to be repeated unless a concrete regression in the corresponding area is introduced.


## Keeper hold movement stabilization — 2026-12-27

- Saat tangkapan sah diamankan, momentum horizontal kiper kini langsung dinolkan. Ini mencegah sisa kecepatan pendekatan membuat kiper bergeser selama bola dibekukan dan mengikuti titik tangan.
- Regression possession diperluas dengan kecepatan awal kiper nonnol dan memastikan komponen horizontal berhenti pada saat possession dimulai.
- Perubahan ini hanya menstabilkan awal fase hold; distribusi tetap memakai impuls fisika sampai animasi lemparan overarm khusus tersedia.


## Backward locomotion selection support — 2026-12-27

- Visual pemain kini mengukur arah gerak terhadap arah hadap untuk mengenali gerak mundur, tanpa mengubah input atau arah hadap karakter.
- Selector animasi memprioritaskan klip authored `Walk_Backwards` / `Run_Backwards` (beserta variasi nama umum), lalu fallback ke klip locomotion yang tersedia bila aset khusus belum diimpor.
- Regression menguji deteksi arah mundur dan urutan prioritas klip. Aset animasi mundur KinemIQ ditemukan (Walk Backwards, CC BY 3.0); klip belum berada di repository, sehingga penggunaan gerak mundur authored masih menunggu file GLB/retarget validation.


- Kandidat klip lari mundur lurus: KinemIQ `Run - backwards`, 2,5 detik / 77 frame / 30 FPS, GLB untuk Godot, CC BY 3.0; atribusi wajib `Open Motion Project by ACCAD / The Ohio State University` ([sumber dan ekspor](https://kinemiq.app/animations/run-backwards/)). Ekspor tersedia lewat KinemIQ Studio; file GLB belum diunggah. Jalur runtime kini sudah mendaftarkan nama file `run_backwards.glb` dan akan memuatnya melalui retarget Humanoid setelah aset tersedia; sebelum itu, fallback Run yang ada tetap dipakai.
- Kandidat sumber CC0 yang lebih baik untuk gerak mundur diagonal: [Walk Backwards Left](https://kinemiq.app/animations/walk-backwards-left/) dan [Walk Backwards Right](https://kinemiq.app/animations/walk-backwards-right/), keduanya 1,3 detik / 41 frame / 30 FPS, GLB tersedia untuk Godot, CC0 1.0. Belum diunduh atau diintegrasikan; kedua file perlu diimpor dan diuji retarget pada rig game sebelum selector dapat menggunakannya.


## Foot-plant IK prototype — 2026-12-27

- Skeleton modifier kini menyimpan anchor kaki dalam koordinat dunia selama fase stance dan memakai solver two-bone untuk mengarahkan paha serta betis ke anchor tersebut. Fase diambil dari posisi klip aktif jika tersedia, atau fase gait visual.
- Regression geometri solver ditambahkan ke workflow; validasi akhir implementasi masih menunggu hasil GitHub Actions dan pemeriksaan visual pada perangkat Android. Fase stance saat ini dibagi dua bagian siklus dan mungkin memerlukan kalibrasi per klip.

## Grab3D planted-foot IK runtime regression — 2026-12-27

- Regression kini menjalankan modifier foot-plant yang sebenarnya pada keempat model Grab3D yang dipilih: teen laki-laki, teen perempuan, hoodie teen, dan child.
- Untuk setiap rig, tes memastikan modifier pasca-retarget tersedia, kaki kiri membuat anchor dunia saat stance, posisi kaki tetap dalam toleransi 4,5 cm setelah pose lari maju, dan lock dilepas ketika locomotion berhenti.
- GitHub Actions run `52041680925` berhasil pada commit `85b132c`; semua empat variasi lulus. Tes ini memvalidasi jalur runtime headless dan geometri pose, bukan kualitas visual akhir atau performa pada perangkat Android.
- Foot planting tetap perlu ditinjau secara visual pada Infinix: kestabilan telapak saat berbelok/berlari, sliding, orientasi sepatu, dan perilaku pada permukaan lapangan.

## Keeper one-hand parry asset candidates — 2026-12-27

- Candidate left hand: KinemIQ `Block - left high`, 2.7 s / 81 frames / 30 fps, GLB export, in-place. Source: Open Motion Project by ACCAD / The Ohio State University; CC BY 3.0. Required credit: `Open Motion Project by ACCAD / The Ohio State University`.
- Candidate right hand: KinemIQ `Block - right high`, 3.1 s / 93 frames / 30 fps, GLB export, in-place. Same CC BY 3.0 source and credit.
- The two one-arm high-block GLBs are now integrated as left/right upper-body parry motions and are combined with the existing physical lateral dive and ball-contact marker. They are not goalkeeper-specific football saves; final acceptance still requires successful four-variant retarget regression and Android visual review.
- Do not substitute the paid PlayerMotion `Parry Right` asset or assume the premium KinemIQ `Does a goalkeeper dive` clip is free.
- Both source GLBs are present in `assets/animations/kinemiq_cc0/` and registered in the native KinemIQ action map. The runtime action-state regression also verifies that parry playback does not fall back to locomotion before the GetUp transition.


## Football skill contact physics regression — 2026-12-27

- Tes Godot headless `tests/test_skill_contact_sync.gd` kini menjalankan sembilan skill: Step Over, Body Feint, Roulette, Elastico, Rainbow Flick, Heel Flick, Nutmeg, Bicycle Kick, dan Power Shot.
- Setiap skill harus memicu marker kontak animasi, mengantrekan aksi bola tanpa impuls pada fase render, menerapkan impuls nonnol dan membangunkan rigid body pada physics tick, lalu mempertahankan status aksi terpakai dengan antrean kosong pada tick berikutnya.
- GitHub Actions run `52047499406` pada commit `a5968bec1194f51710659019a36039042765797d` berhasil. Pemeriksaan tidak membandingkan besar kecepatan antar-tick karena damping dan solver fisika normal dapat mengubahnya.
- Ini membuktikan kontrak sinkronisasi headless, bukan kualitas visual gerakan skill atau performa Android. Sembilan skill masih memakai pose prosedural; mocap sepak bola khusus tetap menjadi pekerjaan terpisah.


## Variasi gaya sprint per pemain — 2026-12-27

- Setiap pemain memperoleh salah satu dari empat karakteristik sprint berdasarkan indeks roster: balanced footballer, power runner, agile runner, atau ninja/Naruto-inspired.
- Keempat gaya memakai animasi dasar humanoid yang sama lalu menerapkan offset tulang setelah retarget. Gaya ninja mencondongkan torso dan menyapu kedua lengan ke belakang; ini pose orisinal yang terinspirasi trope anime, bukan aset/karakter Naruto.
- Sistem menggunakan tulang upper/lower arm, spine, upper chest, dan head yang sudah dipetakan ke Humanoid. Tidak mengubah kecepatan, tabrakan, atau root motion gameplay.
- Regression test ditambahkan pada seluruh empat rig Grab3D untuk memastikan gaya ninja menghasilkan pose lengan simetris yang berbeda.
- Sumber animasi dasar tambahan yang diprioritaskan: KinemIQ / Quaternius Universal Animation Library, CC0 1.0 (GLB/FBX; bebas komersial, tanpa atribusi wajib). Sumber run sprint: https://kinemiq.app/animations/run-sprint/. Pustaka 35 animasi: https://github.com/Kinemiq/free-game-animations.
- Catatan: gaya ini adalah overlay prosedural; kualitas visual akhir dan orientasi sumbu tulang tetap perlu diperiksa pada perangkat Android. Tidak ada APK yang dibuat.


## Expanded sprint personality set — 2026-12-27

- Roster locomotion now cycles through six deterministic sprint personalities: balanced footballer, power runner, agile runner, ninja/Naruto-inspired, long-stride runner, and high-knee runner.
- Long-stride emphasizes broader arm drive and hip extension; high-knee uses compact arm carriage and alternating thigh lift. All remain post-retarget pose overlays and do not modify gameplay velocity or root motion.
- The four selected Grab3D youth rigs now test that ninja, long-stride, and high-knee arm poses are measurably distinct. CI is pending for this expansion; Android visual review is still required before final acceptance.


## Close-control locomotion overlay — 2026-12-27

- The existing possession flag now reaches the post-retarget skeleton modifier. Players carrying the ball use a restrained forward focus, compact arm carriage, and alternating arm movement during locomotion; the same overlay applies while sprinting with the ball.
- The overlay changes skeletal pose only. It does not alter ball position, player velocity, dribble force, or physics contact timing.
- Grab3D youth visual regression now checks distinct close-control sprint and dribble poses across the four imported body variants. CI is pending; device visual review remains required.


## Directional foot-plant regression — 2026-12-27

- Regression Grab3D kini menguji anchor telapak kaki kiri ketika overlay sprint, gerak menyamping, dan belokan aktif bersamaan. Setelah klip maju berjalan, telapak harus tetap berada dalam toleransi 4,5 cm dari anchor dunia pada keempat rig youth yang dipilih.
- Pemeriksaan ini memvalidasi kestabilan geometri solver di bawah overlay arah; belum membuktikan kualitas visual, permukaan lapangan tidak rata, atau performa pada Android.


## Aerial second-ball defensive coverage — 2026-12-27

- AI defending teams now use the same predicted aerial landing focus as the first chaser when selecting opponent threats, shaping passing-lane cover, and shifting their compact defensive block.
- Attacking support lanes and sprint-distance decisions also use the landing focus, keeping team movement coherent while the ball is airborne; grounded-ball behavior continues to use the ball's current position.
- This is a tactical target adjustment only: it does not invent or trigger an unverified heading animation, nor does it alter ball physics or player movement speed.
- GitHub Actions validation is running for the change. Headless regression does not replace Android visual review of crowding, contest spacing, or actual match feel.


## Low rebound second-ball prediction — 2026-12-27

- Aerial interception now recognizes short, low-height rebound hops using a smaller vertical-height threshold and a bidirectional vertical-speed threshold. This lets the AI estimate the landing point of a ball that has bounced off the pitch or a player without requiring a high clearance.
- Grounded, stationary/rolling-height balls remain on the existing ground-ball path; the prediction still clamps chase time and accounts for horizontal drag.
- Dedicated headless regressions cover low rising and low descending rebounds in addition to the existing high aerial and grounded cases. Android match feel and actual bounce tuning still require on-device review.


## Reachability-based loose-ball chaser selection — 2026-12-27

- AI chaser selection now ranks eligible outfield teammates by estimated arrival time at the current ball focus (the predicted landing point for aerial and rebound balls), rather than raw straight-line distance alone.
- The estimate accounts for horizontal momentum toward or away from the target and uses the same team/difficulty movement-speed baseline as the AI movement controller. Lateral momentum does not incorrectly improve straight-line arrival time.
- Existing eligibility rules remain: the controlled player, goalkeepers, and players still in fall recovery are not assigned as AI chasers. Existing chaser assignment is retained unless another eligible teammate is predicted to arrive at least 0.18 seconds sooner, reducing frame-to-frame role oscillation.
- Headless unit coverage checks approaching, receding, lateral, zero-distance, and safe fallback cases. This validates deterministic ranking logic, not the final feel of match AI on Android.
