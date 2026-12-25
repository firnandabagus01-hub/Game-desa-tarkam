# Animation dan Skill — TARKAM SORE

## Animation Driver
Pengendali keadaan gerak: idle, walk, run, sprint, dribble, pass,
shoot, tackle, skill, fall, dan recover. Saat ini menyediakan transisi
dasar dan gerak visual prosedural. Ini belum merupakan animasi skeletal
final atau motion-capture.

## Skill Controller
Mendaftarkan sembilan skill dan mengatur durasi, cooldown, sinyal,
serta respons awal terhadap pemain dan bola.

## Integrasi berikutnya
- Hubungkan driver dengan rig humanoid dan AnimationTree.
- Buat klip animasi khusus untuk tiap skill.
- Validasi jarak bola, arah hadap, stamina, dan kontak pemain.
- Pastikan skill tidak memberi impuls bola dari jarak yang tidak wajar.
- Hubungkan tombol skill pada HUD pertandingan.
