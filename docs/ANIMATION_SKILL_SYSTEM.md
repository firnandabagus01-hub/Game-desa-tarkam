# Animation dan Skill — TARKAM SORE

## Animation Driver
Pengendali keadaan gerak: idle, walk, run, sprint, dribble, pass,
shoot, tackle, skill, fall, dan recover. Saat ini menyediakan transisi
dasar dan gerak visual prosedural. Ini belum merupakan animasi skeletal
final atau motion-capture.

## Skill Controller
Mendaftarkan sembilan skill: Step Over, Body Feint, Roulette, Elastico,
Rainbow Flick, Heel Flick, Nutmeg, Bicycle Kick, dan Power Shot. Driver
memilih pose unik sesuai ID skill, mengirim progres animasi yang dinormalisasi,
serta mengembalikan rig ke locomotion setelah aksi selesai.

Kontak bola dipicu pada marker animasi (42% durasi) dan impuls dijadwalkan
untuk physics tick berikutnya. Regression menguji kesembilan skill agar
impuls hanya diterapkan sekali. Pose yang tersedia masih prosedural; belum
boleh dianggap sebagai sembilan klip motion-capture.

## Integrasi berikutnya
- Integrasikan klip sepak bola mocap yang lolos inspeksi skeleton/retarget.
- Pertahankan marker kontak dan physics tick saat mengganti pose prosedural.
- Validasi jarak bola, arah hadap, stamina, dan kontak pemain.
- Hubungkan tombol skill pada HUD pertandingan.
