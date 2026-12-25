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

- Menu utama, pengaturan durasi babak dan kesulitan.
- Pembuatan nama tim, warna kostum, penyimpanan tim lokal.
- Roster lima pemain; edit nama, umur, posisi, dan nomor punggung.
- Karakter prosedural dengan kepala, rambut, wajah, torso, lengan, kaki, dan sepatu.
- Gerakan kaki/tangan prosedural, akselerasi, rotasi, dan animasi aksi.
- Lapangan kampung, gawang, warung, rumah, pohon kelapa, dan penonton.
- Bola fisika, dribble jarak dekat, operan, tembakan, tekel, dan pergantian pemain.
- Sembilan skill dengan efek gameplay dan pose animasi.
- AI rekan tim, lawan, penjaga gawang, dan perilaku penyelamatan sederhana.
- Skor, jam pertandingan, dua babak, jeda, layar hasil, dan rematch.

## Status pembangunan

Fitur di atas sudah ditulis dan dihubungkan di repositori. **Godot 4.4.1 berhasil mengimpor proyek dan menjalankan scene utama secara headless melalui GitHub Actions.** Uji langsung di Godot Android, kontrol sentuh/performa perangkat, dan ekspor APK masih menunggu tahap akhir.

Lihat:
- `docs/MASTER_PLAN.md`
- `docs/IMPLEMENTATION_STATUS.md`
- `docs/ANIMATION_SKILL_SYSTEM.md`
- `docs/MATCH_SYSTEM.md`
- `docs/VILLAGE_ENVIRONMENT.md`
