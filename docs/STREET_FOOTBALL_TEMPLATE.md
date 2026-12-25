# TARKAM SORE — Street Football Visual & Gameplay Template

Dokumen ini adalah acuan wajib sebelum membuat atau menerima aset dan fitur. FIFA Street 2 menjadi referensi pengalaman (tempo, framing, trik, duel, arena urban), bukan sumber untuk menyalin aset, karakter, logo, suara, UI, atau level proprietary.

## 1. Identitas visual yang dikunci

- Genre: street football 3D, 5v5, Android landscape, offline.
- Nuansa: pertandingan sore di lapangan kampung/urban Indonesia; ekspresif, penuh energi, dekat dengan pemain.
- Presentasi: kamera pertandingan dinamis, framing aksi dan bola; bukan kamera first-person atau kamera yang menempel kaku pada satu pemain.
- Karakter: stylized-realistic manusia, bukan kapsul, bola, atau susunan primitive sebagai model final.
- Arena: lapangan kecil berpagar/pembatas yang konsisten, permukaan tanah/aspal yang masuk akal, lingkungan urban/kampung yang membingkai permainan.

## 2. Template karakter (wajib untuk setiap pemain)

Setiap karakter harus berupa model 3D ber-skinning dengan skeleton humanoid yang konsisten. Bentuk dasar wajib:
- Kepala dengan bentuk rahang, pipi, telinga, dahi, dan leher yang proporsional.
- Wajah dengan mata berarah benar, kelopak/alis, hidung, bibir, dan ekspresi netral yang terbaca pada jarak kamera gameplay.
- Rambut sebagai mesh/hairstyle terpisah yang mengikuti kepala; bukan satu bola polos.
- Torso, bahu, lengan atas/bawah, siku, pergelangan, telapak/tangan; panggul, paha, lutut, betis, pergelangan, sepatu.
- Pakaian sebagai mesh yang mengikuti skeleton; jersey, celana, kaus kaki, sepatu, variasi warna dan detail.
- Pivot dan orientasi karakter konsisten: forward lokal -Z, up +Y; skala meter; root di lantai.

### Skeleton contract

Gunakan nama tulang standar humanoid (atau mapping eksplisit):
- Root/Hips, Spine, Chest, Neck, Head.
- Left/RightShoulder, UpperArm, LowerArm, Hand.
- Left/RightUpperLeg, LowerLeg, Foot, Toes.
- Semua mesh karakter harus terikat ke skeleton yang sama dan diuji deformasinya pada bahu, siku, panggul, lutut, dan pergelangan.

### Variasi roster

Sediakan beberapa siluet rambut, bentuk wajah, warna kulit, tinggi/bentuk tubuh, jersey, celana, dan sepatu. Jangan membuat variasi hanya dengan mengganti warna satu mannequin.

## 3. Template animasi dan state machine

Animasi final harus berupa clip skeletal yang dapat di-blend. Pose procedural hanya boleh menjadi fallback/debug, bukan animasi final.

| Kelompok | Clip wajib |
|---|---|
| Locomotion | Idle, walk, jog, sprint, stop, turn-left/right, strafe |
| Ball | Receive, trap, dribble-slow, dribble-fast, shield |
| Passing | Short-pass, driven-pass, lofted-pass |
| Shooting | Shot, power-shot, volley, bicycle-kick |
| Skill | Step-over, body-feint, roulette, elastico, rainbow-flick, nutmeg |
| Defense | Jockey, press-run, standing-tackle, slide-tackle, stumble, fall, get-up |
| Keeper | Set, shuffle, catch-high, catch-low, parry, dive-left/right, recover |
| Aerial | Jump, header, land |

State machine wajib memakai transition duration, interrupt rules, dan root-motion policy yang konsisten. Clip aksi tidak boleh membekukan input gerak tanpa alasan; animasi kaki harus sinkron dengan kontak bola.

## 4. Template arena

- Dimensi arena ditetapkan sebagai satu sumber konfigurasi; garis, collision, kamera, gawang, dan spawn harus memakai dimensi yang sama.
- Batas arena terlihat dan dapat dimainkan; tidak ada pagar yang memotong mulut gawang.
- Gawang memiliki ukuran, jaring, collision tiang/bilah, dan deteksi gol yang konsisten.
- Material tanah/aspal memiliki skala tekstur realistis; hindari pola retak berulang yang jelas.
- Dekorasi tidak boleh menutupi garis pandang atau mengganggu collision pemain/bola.
- Tambahkan penonton, lampu, rumah/tembok, grafiti, dan detail arena secara modular dengan budget performa Android.

## 5. Template kamera pertandingan

- Landscape 16:9.
- Kamera elevated three-quarter/broadcast, mengikuti titik tengah aksi antara bola dan pemain aktif.
- Dead-zone kecil agar kamera tidak bergetar mengikuti setiap langkah.
- Damping posisi dan rotasi; look-ahead sesuai kecepatan bola.
- Batas pitch/yaw/distance; arena dan bola tetap terbaca.
- Kamera tidak menembus tanah, bangunan, atau batas arena.
- Sentuhan area kamera dipisah dari area joystick dan tombol aksi.

## 6. Template kontrol sentuh

- Kiri: joystick analog dengan dead-zone dan respons proporsional.
- Kanan: tombol aksi bulat, ukuran dan jarak aman untuk ibu jari.
- Menyerang: Pass, Shoot, Through, Loft, Skill.
- Bertahan: Tackle, Pressure (hold), Clear, Switch, Slide.
- Sprint terpisah (hold); release wajib menghentikan sprint/pressure yang sesuai.
- Mode menyerang/bertahan harus berdasarkan penguasaan bola aktual, bukan sekadar pemain terdekat yang dapat menyebabkan flicker.
- Tombol tidak boleh saling menimpa, keluar layar, atau tertutup elemen lain pada rasio layar Android.
- Semua tombol harus punya feedback tekan, cooldown/validasi jarak, dan hasil gameplay yang dapat diamati.

## 7. Template acceptance test

Fitur tidak dinyatakan selesai hanya karena script berhasil di-import. Setiap milestone wajib melewati:
1. Godot import tanpa parse/resource error.
2. Main scene berjalan headless.
3. Android ARM64 export.
4. Uji visual di perangkat: siluet, wajah, material, kamera, arena.
5. Uji input fisik: tap, hold, release, multi-touch joystick + aksi + kamera.
6. Uji gameplay: operan, tembakan, kontrol bola, skill, tackle, keeper, gol, reset.
7. Uji performa dan suhu pada perangkat target.

## 8. Tahapan penerapan

A. Foundation: kontrak skala, orientasi landscape, ukuran arena, camera rig, input zones.
B. Character asset: model humanoid ber-skeleton, material, UV, roster variation.
C. Animation: retarget clips, state machine, ball-contact events, keeper actions.
D. Arena: blockout terukur, collision, gawang, material, lighting, crowd.
E. Gameplay: ball control, passing/shooting, skill combos, defense, keeper AI.
F. HUD: layout responsif, mode context, hold/release, visual feedback.
G. Device acceptance: uji langsung dan perbaikan berdasarkan temuan.

## 9. Aturan kualitas

Jika wajah tidak terbaca sebagai wajah manusia, proporsi anatomi rusak, kaki meluncur, kontak bola tidak sinkron, kamera kehilangan bola, arena tidak terbaca, atau kontrol tidak konsisten, milestone harus ditolak dan diperbaiki. Jangan menutupi kegagalan dengan menambah dekorasi atau efek.
