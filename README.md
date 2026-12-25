# TARKAM SORE

Game sepak bola tarkam 3D bergaya street-football Indonesia, dibangun dengan Godot 4 untuk Android.

## Arah proyek

- Offline-first, tanpa login dan tanpa koneksi internet saat bermain.
- Android ARM64 dengan renderer Compatibility.
- Pertandingan 5 lawan 5.
- Suasana lapangan kampung menjelang sore: rumah, warung, pohon kelapa, penonton, dan cahaya senja.
- Karakter manusia low-poly bergaya realistis dengan kelompok umur anak-anak, remaja, dan dewasa.
- Menu dan presentasi street-football orisinal; tidak menggunakan aset, logo, musik, atau UI FIFA.

## Fitur yang sudah masuk ke kode

- Menu utama, ikon aplikasi orisinal, pengaturan durasi babak dan kesulitan.
- Pembuatan nama tim, warna kostum, enam lambang, tiga formasi 5v5, dan penyimpanan lokal.
- Roster lima pemain; edit nama, umur, posisi, nomor punggung, warna kulit, dan gaya rambut.
- Karakter prosedural dengan kepala, rambut, wajah, torso, lengan, kaki, dan sepatu.
- Gerakan kaki/tangan prosedural, akselerasi, rotasi, animasi aksi, jatuh-pulih, dan efek visual skill.
- Lapangan kampung, gawang, warung, rumah, pohon kelapa, dan penonton.
- Bola fisika, dribble, umpan ke rekan yang lebih maju, tembakan, tekel dengan cooldown, dan pergantian pemain.
- Kick-off, lemparan ke dalam, tendangan sudut, tendangan gawang, dan hitung mundur restart.
- HUD dan kontrol sentuh responsif, kamera orang ketiga mengikuti bola, serta hasil pertandingan dengan statistik aksi.
- Efek suara orisinal, ambience penonton kampung, dan volume yang tersimpan lokal.
- Sembilan skill dengan efek gameplay dan pose animasi.
- AI rekan tim, lawan, penjaga gawang, dan perilaku penyelamatan sederhana.
- Skor, jam pertandingan, dua babak, jeda, layar hasil, dan rematch.

## Status pembangunan

Fitur di atas sudah ditulis dan dihubungkan di repositori. **Godot 4.4.1 berhasil mengimpor proyek dan menjalankan scene utama secara headless melalui GitHub Actions.** APK Android ARM64 versi 0.1.3 sudah berhasil diekspor, ditandatangani untuk debug, dan lolos verifikasi tanda tangan serta metadata paket. Uji langsung pada perangkat Android tetap diperlukan untuk memastikan kontrol sentuh, grafis, dan performa.

Lihat:
- `docs/MASTER_PLAN.md`
- `docs/IMPLEMENTATION_STATUS.md`
- `docs/ANIMATION_SKILL_SYSTEM.md`
- `docs/MATCH_SYSTEM.md`
- `docs/VILLAGE_ENVIRONMENT.md`
- `docs/ANDROID_EXPORT.md`
## Membuka dan menguji di Godot Editor

Panduan untuk mengimpor branch pengembangan, menjalankan scene utama di Godot 4.4.1, dan menguji gameplay secara manual tersedia di [`docs/GODOT_EDITOR_TEST.md`](docs/GODOT_EDITOR_TEST.md). Pengujian di Godot Editor tidak memerlukan APK.


## Acuan desain dan kualitas

- [Template Street Football: visual, karakter, animasi, kamera, arena, kontrol, dan acceptance test](docs/STREET_FOOTBALL_TEMPLATE.md)
