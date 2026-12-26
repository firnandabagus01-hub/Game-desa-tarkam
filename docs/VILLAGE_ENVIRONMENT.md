# Lingkungan Kampung TARKAM SORE

## Status integrasi
`TarkamVillageEnvironment` sudah dipasang pada jalur runtime aktif. `scripts/main.gd` membuat node lingkungan dan memasang `village_environment.gd` saat scene utama siap. Lingkungan bukan lagi sekadar modul contoh yang menunggu dipasang.

## Komponen yang dibangun
- Lapangan tanah/rumput, garis kapur, lingkaran tengah, area penalti, dan collision permukaan.
- Gawang sederhana.
- Rumah kampung, warung, pohon kelapa, detail sekitar, dan penonton.
- Pencahayaan sore dan material prosedural.

## Batas kualitas yang masih terbuka
- Geometri bangunan, penonton, pohon, dan gawang masih sederhana/prosedural.
- Penonton belum memiliki animasi individu.
- Belum ada audio keramaian crowd yang terhubung ke reaksi spesifik penonton.
- Belum ada pemeriksaan visual pada Android untuk keterbacaan garis, kedalaman lingkungan, occlusion, dan frame rate.
- Batas lapangan, collision, dan koordinat gol di `main.gd` harus tetap konsisten dengan ukuran lapangan yang dibangun di sini.

## Kriteria penerimaan
1. Pemain dan bola tidak jatuh menembus pitch.
2. Garis lapangan dan gawang cocok dengan koordinat aturan.
3. Objek latar tidak menghalangi kamera atau kontrol pemain.
4. Lingkungan tidak menghasilkan lonjakan frame time yang mengganggu.
5. Tampilan terasa seperti lapangan kampung sore, bukan arena kosong.