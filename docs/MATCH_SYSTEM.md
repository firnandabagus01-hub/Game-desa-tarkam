# Sistem Pertandingan TARKAM SORE

## Sumber kebenaran runtime

Pertandingan yang dimainkan saat ini diorkestrasi oleh `scripts/main.gd` bersama `TarkamMatchFlowController`. Jangan menganggap modul tambahan aktif hanya karena file-nya tersedia.

### Sistem yang benar-benar dipakai
- `main.gd`: roster, pergerakan pemain dan AI, bola, gol, bola keluar, restart, kamera, HUD, pause, rematch, dan statistik.
- `MatchFlowController`: fase pre-match, babak pertama, halftime, babak kedua, full-time, pause/resume, jam, dan skor internal flow.
- `TarkamVillageEnvironment`: arena, lapangan, collision tanah, gawang, rumah, warung, pepohonan, dan penonton.
- `AnimationDriver`, `SkillController`, `AudioManager`: aksi karakter, skill, cue suara dan ambience.

### Modul tambahan yang belum menjadi otoritas runtime
- `MatchManager.gd` adalah pengelola skor/jam alternatif dan belum dipakai oleh scene pertandingan.
- `MatchRules.gd` adalah prototipe aturan lapangan alternatif dan belum dipakai oleh scene pertandingan.
- `TeamTactics.gd` belum mengendalikan AI aktif.
- `AIController.gd`, `PlayerController.gd`, dan `BallController.gd` bukan pengendali utama actor/bola yang dibuat oleh `main.gd`.

Jangan mengaktifkan modul paralel ini sebelum memindahkan tanggung jawab dengan tes regresi; dua pengelola skor, jam, aturan, atau AI akan membuat state bertentangan.

## Kontrak pertandingan
1. Match start mengatur skor, statistik, formasi, bola, timer, ambience, dan kick-off.
2. Jam hanya berjalan saat permainan aktif, berhenti saat restart, pause, dan halftime.
3. Gol dinilai dari sisi serang aktif; seluruh bola harus melewati garis, berada di dalam sisi tiang, di bawah mistar, dan tidak menyentuh tanah di luar permukaan.
4. Throw-in, corner, dan goal kick menentukan tim berdasarkan last touch.
5. Saat halftime kedua tim bertukar sisi dan arah serang; operan, tembakan, clearance, AI, kiper, restart, dan penilaian gol harus mengikuti arah baru.
6. Pause menghentikan fisika, input dan jam; resume mengembalikan state bola.
7. Full-time menghentikan pertandingan dan menampilkan hasil; rematch mengembalikan sisi, formasi, timer, statistik dan bola ke keadaan awal.
8. Kembali ke menu menghentikan timer/ambience, menghapus countdown dan kontak bola tertunda, memulihkan pemain default, serta menutup panel overlay.

## Batas aturan saat ini
- Belum ada offside, pelanggaran, kartu, penalti, atau referee choreography.
- Kiper masih memakai respons procedural, bukan sistem tangkapan/animasi skeletal penuh.
- Penentuan gol dan garis masih berbasis koordinat arena, bukan Area3D/trigger volume per gawang.
- Semua kondisi restart dan pergantian sisi wajib mendapat regression test sebelum dinyatakan final.
Geometri bola dan garis berada di `scripts/tarkam/gameplay/match_geometry.gd` dan memiliki tes regresi headless tersendiri.

Bola memakai massa 0,43 kg, friction 0,65, bounce 0,22, dan continuous collision detection. Last-touch diperbarui oleh tendangan, dribble, skill, tekel, serta kontak fisik bola dengan pemain.
