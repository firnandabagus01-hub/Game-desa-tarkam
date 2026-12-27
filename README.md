# TARKAM SORE

Game sepak bola tarkam 3D bergaya street-football Indonesia, dibangun dengan Godot 4 untuk Android.

## Arah proyek

- Offline-first, tanpa login dan tanpa koneksi internet saat bermain.
- Android ARM64 dengan renderer Compatibility.
- Pertandingan 5 lawan 5.
- Suasana lapangan kampung menjelang sore: rumah, warung, pohon kelapa, penonton, dan cahaya senja.
- Target karakter stylized-realistic: humanoid berskeleton, wajah dan rambut terbaca, variasi proporsi serta warna kulit.
- Menu dan presentasi street-football orisinal; tidak menggunakan aset, logo, musik, atau UI FIFA.
- Semua aset dan layanan harus gratis tanpa billing, langganan, atau trial berbayar.

## Fitur yang sudah diintegrasikan ke kode

- Menu utama, pengaturan tim, warna kostum, emblem, formasi 5v5, dan penyimpanan lokal.
- Roster pemain dengan pengaturan nama, umur, posisi, nomor punggung, warna kulit, dan gaya rambut.
- Lapangan kampung, gawang, warung, rumah, pohon kelapa, dan penonton.
- Bola fisika, dribble, umpan, tembakan, tekel, pergantian pemain, dan restart pertandingan.
- HUD, kontrol sentuh, kamera mengikuti permainan, statistik, dan layar hasil.
- Audio sintetis orisinal untuk musik menu, ambience kampung, cue pertandingan, serta sembilan entri skill.
- AI rekan tim, lawan, dan penjaga gawang.

Daftar ini menjelaskan integrasi kode, bukan bukti bahwa setiap fitur sudah lulus uji perangkat atau memenuhi target visual.

## Status karakter 3D

- Loader mendukung model humanoid GLB berskeleton; procedural humanoid masih menjadi fallback.
- Aset yang saat ini tersimpan di repositori: `assets/characters/base_bodies/man-slim.glb`.
- Model tersebut memiliki 24 joint dan klip animasi Walk serta Run; tidak memiliki klip Idle.
- Model ini merupakan base mesh generik, bukan karakter final yang sudah disesuaikan dengan seluruh kostum dan variasi pemain TARKAM SORE.
- Tiga varian lain (`man-average.glb`, `man-heavy.glb`, dan `man-short.glb`) belum tersedia pada aset yang saat ini terlacak di repositori.
- Kesesuaian tampilan, animasi, material kostum, dan performa model pada perangkat Android belum tervalidasi.

## Audit sistem dan validasi

- [Peta 22 sistem, cara kerja yang diharapkan, audit kesesuaian, dan bug tersisa](docs/SYSTEM_ARCHITECTURE_AND_AUDIT.md)
- [Status implementasi dan keputusan perbaikan](docs/IMPLEMENTATION_STATUS.md)
- [Aturan dan alur pertandingan](docs/MATCH_SYSTEM.md)

Godot 4.4.1 telah berhasil mengimpor proyek, menjalankan scene utama, dan melewati tes headless untuk roster/formasi, AI spacing dan oper/tembak, HUD, joystick, animasi, lifecycle Android, geometri bola/gawang, tutorial, transisi laga, serta alur babak pada commit validasi terbaru.

Workflow Android pernah mengekspor APK debug ARM64 pada revisi lama. **Tidak ada APK baru yang dibuat dalam rangkaian audit ini**; export tetap manual dan ditunda sampai perbaikan kode selesai.

Hasil CI tidak membuktikan bahwa sentuhan, tampilan visual, FPS, panas perangkat, atau black screen sudah benar pada HP. Pengujian langsung pada perangkat tetap menjadi gerbang akhir.

## Mengambil aset humanoid gratis

Dari root proyek, jalankan:

```bash
bash tools/fetch_free_assets.sh
```

Script mengunduh empat base-body GLB dari vinish.dev dengan lisensi CC BY 4.0, arsip animasi opsional, teks lisensi/kredit, dan membuat checksum. File yang sudah ada tidak ditimpa. Karena itu, model `man-slim.glb` yang sudah ada tetap dipertahankan, sedangkan varian lain dapat diunduh jika belum tersedia.

Sebelum menggunakan aset yang baru diunduh, periksa checksum dan atribusi lisensinya. Arsip animasi tambahan belum otomatis di-retarget ke semua karakter. Jangan menganggap milestone karakter selesai sebelum model, kostum, dan animasinya terlihat benar dalam game pada Android.

## Dokumentasi

- `docs/MASTER_PLAN.md`
- `docs/IMPLEMENTATION_STATUS.md`
- `docs/ANIMATION_SKILL_SYSTEM.md`
- `docs/MATCH_SYSTEM.md`
- `docs/VILLAGE_ENVIRONMENT.md`
- `docs/ANDROID_EXPORT.md`
- `docs/GODOT_EDITOR_TEST.md`
- [Template Street Football](docs/STREET_FOOTBALL_TEMPLATE.md)
- [Daftar sumber dan lisensi aset](docs/ASSET_CREDITS.md)
