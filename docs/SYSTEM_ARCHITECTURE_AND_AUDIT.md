# TARKAM SORE — Peta Sistem, Kontrak Perilaku, dan Audit

Dokumen ini menjadi sumber acuan arsitektur dan pemeriksaan. Status tidak boleh dinaikkan hanya karena file atau fungsi tersedia: `TERINTEGRASI` berarti dipakai oleh jalur permainan aktif; `TES OTOMATIS` berarti ada assertion yang benar-benar dijalankan CI; `PERLU UJI ANDROID` berarti sentuhan, tampilan, performa, atau perilaku fisik belum dibuktikan pada perangkat.

## Arsitektur runtime yang ditemukan

- `scenes/main.tscn` memulai `scripts/main.gd` dan `MenuManager`.
- `main.gd` adalah orkestrator aktif untuk arena, pemain, bola, tim, kamera, HUD, AI, aturan bola keluar/gol, restart, dan alur babak.
- `MenuManager` membangun menu dan mengirim konfigurasi pertandingan.
- `TarkamVillageEnvironment` dibuat saat `main.gd._ready()`; lingkungan bukan scene terpisah.
- `TarkamMatchFlowController`, `TarkamAnimationDriver`, `TarkamSkillController`, `TarkamAudioManager`, dan `VirtualJoystick` dipakai oleh jalur aktif.
- `TarkamMatchManager`, `TarkamMatchRules`, `TarkamAIController`, `TarkamPlayerController`, `TarkamBallController`, dan `TarkamTeamFactory` adalah modul tambahan yang belum menjadi sumber otoritatif bagi pertandingan aktif. Jangan menganggap perilakunya otomatis memengaruhi pertandingan.
- Banyak sistem aktif masih terpusat dalam `main.gd` (sekitar 73 KB pada audit ini). Ini meningkatkan risiko state ganda dan regresi; pemisahan modul dilakukan bertahap, bukan dengan mengganti prototipe yang sudah berjalan.

## Peta 22 sistem dan status bukti

| # | Sistem | Kontrak perilaku yang wajib | Implementasi aktif yang ditemukan | Status audit |
|---:|---|---|---|---|
| 1 | Menu utama | Navigasi berfungsi; mulai hanya jika roster valid; kembali dari laga aman. | `MenuManager`, `main.tscn`. | Terintegrasi; navigasi sentuh dan layout perangkat perlu uji Android. |
| 2 | Transisi/loading | Menunjukkan status persiapan, mencegah input ganda, tidak pernah menyisakan layar hitam. | Overlay transisi animasi tampil sebelum setup pertandingan/kick-off; arena tetap dipersiapkan sejak startup (bukan progress loading aset async). | Terintegrasi; durasi dan tampilan perlu uji Android. |
| 3 | Profil dan simpanan | Data tim/pemain valid, tersimpan atomik, dapat dibaca kembali tanpa tertukar. | `SaveManager`, `TeamData`, `PlayerProfile`. | Tes simpan bernama tersedia; validasi data rusak dan round-trip roster perlu diperluas. |
| 4 | Pembentukan tim | 5 pemain tiap sisi, 1 kiper + 4 outfield; formasi tidak ditimpa spawn lama. | `main.gd.make_teams()` dan `_apply_team_appearance()`. | Tes scene menguji roster valid, slot GK, spawn formasi, dan pertukaran sisi; perilaku AI role masih perlu skenario lanjutan. |
| 5 | Karakter 3D | Semua profil menampilkan model konsisten, proporsi dan identitas cocok. | `player_visual.gd`, satu GLB humanoid tersedia; fallback prosedural. | Parsial; satu GLB generik, variasi tubuh/sepatu/slot material masih belum setara target. |
| 6 | Rig/animasi | Locomotion dan aksi saling sinkron; pose kembali normal; tidak melayang/jatuh permanen. | `AnimationDriver` + `PlayerVisual`; GLB Walk/Run, idle dan aksi prosedural. | Tes tulang/kurva ada; animasi final, foot contact, fall/recover visual perlu verifikasi. |
| 7 | Kontrol pemain | Joystick lokal, deadzone, batas diagonal, reset saat lepas, gerak kamera-relatif. | `virtual_joystick.gd`, `_physics_process()`. | Regression test joystick tersedia; sentuhan multi-finger dan feel Android belum terbukti. |
| 8 | Tombol aksi | Satu tekan = satu aksi; tombol tahan berhenti saat dilepas; mode tidak menumpuk. | HUD dibuat di `main.gd`; callback pass/shoot/skill/tackle/press/sprint/switch. | Tombol punya test handler, mode serang/bertahan, release sprint/press, dan overlap HUD; sentuhan nyata/multi-finger masih perlu uji Android. |
| 9 | Bola/fisika | Bola bertabrakan dengan tanah/pemain, tendangan hanya saat kontak valid, reset bersih. | `RigidBody3D` di `main.gd`, delayed contact, dribble. | Collision mask, diameter 22 cm/massa 0,43 kg, friction/bounce, dan CCD diperbaiki; uji pantulan/impuls di runtime belum cukup. |
| 10 | AI pemain | Satu chaser stabil, rekan membuka ruang, lawan menutup jalur, tidak saling berebut tanpa alasan. | `move_ai()` aktif di `main.gd`; home AI tidak lagi mengejar bola ketika pemain terkendali sedang menguasainya. | Tes headless memeriksa satu chaser saat bertahan, suppression saat carrier home dekat bola, tendangan ke gawang tanpa receiver, dan umpan ke rekan depan saat ditekan; marking/overlap seluruh formasi masih perlu skenario lanjutan. |
| 11 | Kiper | Posisi menjaga gawang, prediksi tembakan, menyelamatkan lalu pulih. | Logika kiper di `move_ai()`. | Prosedural dan sederhana; bukan tangkapan/animasi skeletal final; perlu skenario uji. |
| 12 | Kamera | Mengikuti pemain terpilih, bola tetap terbaca, tidak lompat saat AI mengejar. | `update_camera()`, orbit sentuh. | Anchor pemain aktif diperbaiki; framing dan gesture perlu uji Android. |
| 13 | Lapangan | Garis, gawang, collision, batas dan geometri aturan konsisten. | `village_environment.gd`; batas di `main.gd`. | Arena aktif; ukuran batas dan garis harus tetap disinkronkan lewat tes. |
| 14 | Lingkungan kampung | Rumah/gang/kebun, warung, pohon, penonton, suasana sore tanpa menutupi lapangan. | Dibangun prosedural saat startup oleh `TarkamVillageEnvironment`. | Terintegrasi; geometri sederhana, kualitas visual/FPS belum dinilai di HP. |
| 15 | Aturan laga | Gol, bola keluar, restart, kick-off, babak, jam pertandingan tidak ganda. | `main.gd` + `MatchFlowController`. | Alur dasar aktif; modul `MatchRules` terpisah tidak terhubung. Edge-case perlu test. |
| 16 | HUD pertandingan | Skor/jam/pemain aktif/tombol terbaca di berbagai ukuran layar. | CanvasLayer dan `_layout_hud()`. | Tes menguji handler, pergantian pemain ke outfield valid, mode serang/bertahan, tombol tahan, dan overlap; safe-area serta sentuhan nyata masih perlu uji Android. |
| 17 | Audio | Cue sesuai aksi; ambience hidup hanya saat laga; volume tersimpan. | `AudioManager`, menu slider. | Terintegrasi; uji perangkat, lifecycle, dan volume perlu dilakukan. |
| 18 | Pause/hasil/rematch | Pause menghentikan input/fisika/jam; resume pulihkan state; rematch reset semua state. | Panel pause/hasil, kembali ke menu, rematch, dan Android focus/back handler. | Tes headless memeriksa pause/back, full-time/result panel, reset rematch, dan kembali ke menu; tampilan visual panel masih perlu uji Android. |
| 19 | Android/performa | Landscape, safe-area, kontrol responsif, FPS/memori stabil. | Godot Compatibility renderer; orientation landscape; app focus loss dan Back ditangani. | Setting landscape/lifecycle diuji headless; CI tidak membuktikan start, safe-area, sentuhan, FPS, panas, atau black screen di perangkat. |
| 20 | Tutorial/cara bermain | Menjelaskan joystick, tombol aksi, pergantian pemain, skill, aturan dan tujuan laga. | `show_tutorial()` kini menjelaskan joystick, kamera, aksi serang/bertahan, sprint, aturan, dan jeda. | Terintegrasi; keterbacaan dan layout perlu uji Android. |
| 21 | Pengaturan | Volume, durasi babak, dan tingkat kesulitan dapat diatur sebelum laga. | `show_settings()`, `AudioManager`, `MatchConfig`. | Pengaturan dasar terintegrasi; opsi grafis, sensitivitas, dan pemetaan ulang tombol belum tersedia. |
| 22 | Pengujian/regresi | Setiap kontrak punya tes yang gagal bila perilaku rusak. | Godot headless + SaveManager, animasi/skill reset, joystick, match flow, geometry, roster/formation, possession, AI chaser/kick, HUD, tutorial, dan match transition. | Cakupan masih perlu diperluas untuk AI marking/support metrics, rules last-touch/restart, dan visual Android. |

## Perbaikan audit langsung

1. `_on_match_requested()` sebelumnya memindahkan pemain terkendali ke `(0, 0.08, 8)` setelah semua slot formasi diterapkan. Ini menimpa slot formasi kelima dan membuat pemain utama tidak berada di posisi formasi yang dipilih. Hard-coded override telah dihapus; posisi kelima sekarang berasal dari `home_team[4].home`.
2. Kamera sebelumnya dapat berpindah anchor ke pemain terdekat dengan bola. Sekarang anchor tetap pemain yang sedang dikendalikan dan hanya memakai lead bola kecil yang dibatasi.
3. Collision mask bola sekarang mencakup layer tubuh pemain, sementara mask pemain tetap membatasi tabrakan antar-kapsul.
4. Tombol GANTI tetap tersedia di kedua mode penguasaan dan ditempatkan terpisah.
5. Arah serang kedua tim sekarang bertukar saat babak kedua; tembakan, operan, AI, kiper, clearance, gol, restart, dan posisi pengambil restart mengikuti arah serang aktif.
6. Reset kick-off/rematch/menu kini membersihkan status jatuh, skill aktif/cooldown, pose animasi, cooldown tekel/kiper/AI, dan kontak bola tertunda.
7. Editor roster kini mewajibkan tepat satu kiper saat mulai laga, menolak nomor punggung ganda, mengizinkan perpindahan kiper bertahap, dan menempatkan profil GK di slot kiper meskipun urutan roster berubah.
8. Penerapan skala visual umur yang berulang pada child GLB telah dikoreksi agar hanya root visual yang diskalakan.
9. Bola memakai ukuran diameter 22 cm dan massa 0,43 kg, material gesek/pantul ringan, serta continuous collision detection untuk mengurangi tembus frame pada tendangan cepat.
10. Aturan gol/lemparan ke dalam dipusatkan pada `match_geometry.gd`: bola harus seluruhnya melewati garis, berada di antara sisi dalam tiang, di bawah mistar, dan di atas tanah. Rel samping dipindah agar bola sempat melewati garis sebelum tertahan.

## Bug/pekerjaan terbuka yang diketahui

- Transisi persiapan pertandingan sudah ada; belum ada progress loading aset asinkron saat boot karena arena masih dibangun saat startup.
- `main.gd` masih menjadi pengelola terlalu banyak subsistem; kontrak state perlu dites sebelum refactor besar.
- `MatchManager` dan `MatchRules` merupakan implementasi paralel yang tidak dipakai oleh pertandingan aktif. Hindari dua sumber kebenaran untuk skor/jam/aturan.
- Modul AI/player/ball controller tambahan tidak otomatis memengaruhi game aktif karena AI utama berjalan di `main.gd`.
- Kontrol aksi punya tes koneksi handler, mode serang/bertahan, release tombol tahan, dan overlap tombol; sentuhan Android, safe-area, dan kamera multi-touch tetap belum terbukti.
- AI kini punya tes chaser, spacing, tembakan saat tak ada receiver, dan umpan saat ada tekanan; metrik jarak seluruh pemain, marking, dan penumpukan formasi masih perlu skenario deterministik.
- Aturan pertandingan masih versi sederhana: offside, foul, free kick, penalty, kartu, dan wasit belum diimplementasikan.
- Model GLB aktif hanya satu model dasar dengan Walk/Run; tidak ada klip Idle skeletal asli. Sepatu, material jersey terpisah, variasi model dan animasi aksi authored masih perlu dikerjakan.
- Kiper masih menggunakan penyelamatan prosedural; belum ada tangkapan tangan/animasi dive skeletal yang memadai.
- Geometri bola dan kepemilikan restart kini diuji pada kedua garis gawang serta garis samping; timing restart dan skenario pantulan/last-touch berulang dalam pertandingan panjang masih perlu diuji.
- Tidak ada bukti runtime Android untuk keluhan layar hitam/jatuh, kualitas latar, orientasi saat start, FPS, atau panas.

- Godot run `51904203804` (#315) lulus seluruh langkah setelah tes save kiper home/away ditambahkan. Tes memverifikasi bola dibersihkan menjauh dari masing-masing gawang dan last-touch diperbarui. Save tetap prosedural, bukan tangkapan/defleksi fisik berbasis kontak.
- Kebocoran audio WAV pada tes scene telah hilang dengan mematikan audio sintetis khusus pada DisplayServer `headless`; runtime normal tetap menggunakan audio.
- Impor `man-slim.glb` melalui Xvfb + software OpenGL Compatibility selesai tanpa error `texture_2d_get` dari dummy renderer. Runner tetap mengeluarkan error `VK_KHR_surface` karena backend Vulkan tidak tersedia, tetapi OpenGL berhasil aktif dan seluruh tes lulus. Kualitas visual GPU/Android belum terbukti.

## Urutan penyelesaian

1. Kunci kontrak arsitektur dan hilangkan spawn/flow/state yang saling menimpa.
2. Tambahkan regression test untuk formasi, fase laga, restart, gol, bola keluar, pause/resume/rematch, lifecycle menu, dan reset skill/animasi.
3. Audit dan perbaiki HUD/control routing serta kamera/touch gesture.
4. Audit AI dan fisika dengan skenario deterministik dan assertions posisi/jarak.
5. Selesaikan jalur animasi/karakter dan konsistensi collision-proporsi.
6. Selesaikan presentasi arena, boot/loading aset, audio dan performa.
7. Jalankan Godot headless regression saja selama fase perbaikan. Android APK workflow hanya dijalankan manual setelah sistem disetujui siap; tidak ada build APK otomatis selama audit bug.

## Aturan status

- `TERINTEGRASI`: jalur aktif memang memanggil sistem.
- `TES OTOMATIS`: assertion spesifik lulus di CI.
- `PERLU UJI ANDROID`: hanya dapat ditutup melalui pengamatan pada perangkat.
- `SELESAI`: semua kontrak terkait lulus, tidak ada bug terbuka yang diketahui, dan bukti uji sesuai jenisnya.

Jangan menyebut game selesai berdasarkan commit, parsing, atau ekspor APK saja.