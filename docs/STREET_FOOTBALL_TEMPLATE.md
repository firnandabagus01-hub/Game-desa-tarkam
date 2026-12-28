# TARKAM SORE — Street Football Visual & Gameplay Template

Dokumen ini adalah acuan wajib sebelum membuat atau menerima aset dan fitur. FIFA Street 2 menjadi referensi pengalaman (tempo, framing, trik, duel, arena urban), bukan sumber untuk menyalin aset, karakter, logo, suara, UI, atau level proprietary.

## 1. Identitas visual yang dikunci

- Genre: street football 3D, 5v5, Android landscape, offline.
- Nuansa: pertandingan sore di kampung Indonesia; ekspresif, penuh energi, dekat dengan pemain. Identitas Indonesia harus terbaca dari arsitektur, material, vegetasi, pakaian, signage, suara, dan suasana warga—bukan tempelan bendera semata.
- Art direction: stylized-realistic 3D bergaya street-football era konsol, proporsi manusia dan material meyakinkan, warna hangat sore; bukan voxel, bukan low-poly kotak, bukan mannequin polos.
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

Sediakan beberapa siluet rambut (cepak, ikal, belah samping, undercut, rambut agak panjang), bentuk wajah, warna kulit Nusantara yang beragam, tinggi/bentuk tubuh, jersey, celana, dan sepatu. Jangan membuat variasi hanya dengan mengganti warna satu mannequin. Wajah harus punya landmark anatomi yang terbaca; hindari mata melayang, hidung menempel salah, mulut tidak simetris, atau rambut seperti helm.

Pakaian dan aksesori harus terasa seperti anak/remaja tarkam Indonesia: jersey klub lokal/futsal tanpa logo merek nyata, kaus oblong, celana olahraga, kaus kaki, sepatu futsal/sepatu bola yang sesuai, gelang kain sederhana. Hindari stereotip atau kostum tradisional yang tidak relevan dengan pertandingan modern.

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

## 4. Identitas Indonesia yang wajib terlihat

Arena harus terasa seperti lokasi nyata di Indonesia, dengan variasi daerah yang masuk akal dan tidak mencampur elemen budaya secara acak:
- Rumah sekitar: rumah kampung tembok sederhana, rumah bata/batako, rumah kayu/panggung bila sesuai wilayah, genteng tanah liat atau seng; warung kecil, teras, pagar bambu/kayu/besi.
- Detail lingkungan: gang kampung, saluran air kecil, tiang listrik dan kabel yang ditata aman secara visual, motor parkir sebagai dekorasi, pot tanaman, jemuran di area luar lapangan, bangku warga, gerobak/warung.
- Vegetasi tropis: pohon pisang, kelapa, pepaya, bambu, tanaman pekarangan dan rumput liar; gunakan komposisi yang alami, bukan hutan generik.
- Lapangan: tanah padat/rumput tipis atau semen sesuai lokasi; bekas sepatu, debu, tambalan, garis kapur sederhana, gawang bambu/besi rakitan dan jaring yang masuk akal. Dimensi dan collision tetap konsisten.
- Suasana: warga menonton dari pinggir, anak-anak, pedagang minuman, suara ayam/kendaraan/jangkrik/keramaian sore secukupnya. Tidak semua arena harus memakai semua elemen.
- Bahasa antarmuka dan signage memakai Bahasa Indonesia yang wajar. Nama tim, pemain, dan arena dibuat fiktif bernuansa lokal; jangan memakai logo klub atau merek tanpa izin.

## 5. Template arena

- Dimensi arena ditetapkan sebagai satu sumber konfigurasi; garis, collision, kamera, gawang, dan spawn harus memakai dimensi yang sama.
- Batas arena terlihat dan dapat dimainkan; tidak ada pagar yang memotong mulut gawang.
- Gawang memiliki ukuran, jaring, collision tiang/bilah, dan deteksi gol yang konsisten.
- Material tanah/aspal memiliki skala tekstur realistis; hindari pola retak berulang yang jelas.
- Dekorasi tidak boleh menutupi garis pandang atau mengganggu collision pemain/bola.
- Tambahkan penonton, lampu, rumah/tembok, grafiti, dan detail arena secara modular dengan budget performa Android.

## 6. Template kamera pertandingan

- Landscape 16:9.
- Kamera elevated three-quarter/broadcast, mengikuti titik tengah aksi antara bola dan pemain aktif.
- Dead-zone kecil agar kamera tidak bergetar mengikuti setiap langkah.
- Damping posisi dan rotasi; look-ahead sesuai kecepatan bola.
- Batas pitch/yaw/distance; arena dan bola tetap terbaca.
- Kamera tidak menembus tanah, bangunan, atau batas arena.
- Sentuhan area kamera dipisah dari area joystick dan tombol aksi.

## 7. Template kontrol sentuh

- Kiri: joystick analog dengan dead-zone dan respons proporsional.
- Kanan: tombol aksi bulat, ukuran dan jarak aman untuk ibu jari.
- Menyerang: Pass, Shoot, Through, Loft, Skill.
- Bertahan: Tackle, Pressure (hold), Clear, Switch, Slide.
- Sprint terpisah (hold); release wajib menghentikan sprint/pressure yang sesuai.
- Mode menyerang/bertahan harus berdasarkan penguasaan bola aktual, bukan sekadar pemain terdekat yang dapat menyebabkan flicker.
- Tombol tidak boleh saling menimpa, keluar layar, atau tertutup elemen lain pada rasio layar Android.
- Semua tombol harus punya feedback tekan, cooldown/validasi jarak, dan hasil gameplay yang dapat diamati.

## 8. Template acceptance test

Fitur tidak dinyatakan selesai hanya karena script berhasil di-import. Setiap milestone wajib melewati:
1. Godot import tanpa parse/resource error.
2. Main scene berjalan headless.
3. Android ARM64 export.
4. Uji visual di perangkat: siluet, wajah, material, kamera, arena.
5. Uji input fisik: tap, hold, release, multi-touch joystick + aksi + kamera.
6. Uji gameplay: operan, tembakan, kontrol bola, skill, tackle, keeper, gol, reset.
7. Uji performa dan suhu pada perangkat target.

## 9. Tahapan penerapan

A. Foundation: kontrak skala, orientasi landscape, ukuran arena, camera rig, input zones.
B. Character asset: model humanoid ber-skeleton, material, UV, roster variation.
C. Animation: retarget clips, state machine, ball-contact events, keeper actions.
D. Arena: blockout terukur, collision, gawang, material, lighting, crowd.
E. Gameplay: ball control, passing/shooting, skill combos, defense, keeper AI.
F. HUD: layout responsif, mode context, hold/release, visual feedback.
G. Device acceptance: uji langsung dan perbaikan berdasarkan temuan.

## 10. Aturan kualitas

Jika wajah tidak terbaca sebagai wajah manusia, proporsi anatomi rusak, kaki meluncur, kontak bola tidak sinkron, kamera kehilangan bola, arena tidak terbaca, atau kontrol tidak konsisten, milestone harus ditolak dan diperbaiki. Jangan menutupi kegagalan dengan menambah dekorasi atau efek.


## 11. Kebijakan biaya dan lisensi aset (wajib)

- Biaya proyek: Rp0. Tidak boleh ada pembelian, langganan, free trial yang berakhir berbayar, API berbayar, layanan cloud berbayar, atau kewajiban upgrade.
- Engine/tool: Godot dan tool open-source/gratis yang tidak memerlukan billing.
- Aset prioritas: CC0/Public Domain. CC BY boleh digunakan hanya jika file lisensi dan kredit pencipta disimpan di repo dan kredit ditampilkan di credits game. Jangan gunakan aset dengan lisensi tidak jelas, NC/ND, atau larangan penggunaan game tanpa pemeriksaan dan persetujuan.
- Jangan menganggap tombol "download free", "name your price", atau preview gratis berarti seluruh pack gratis. Verifikasi file yang benar-benar diunduh dan lisensinya.
- Jangan menautkan aset eksternal ke build runtime. Semua aset yang dipakai harus disimpan lokal di repository, ukuran dan lisensinya dicatat.
- Sebelum integrasi: periksa file, lisensi, skala, orientasi, jumlah polygon, material, skeleton, animasi, dan performa Android. Jika gagal salah satu syarat, tolak aset tersebut.

### Kandidat gratis yang sudah ditemukan (belum otomatis diintegrasikan)

- Indonesian Kampung Village GLB — CC0 1.0, 3.1 MB, 19,244 triangles; cocok sebagai referensi/set dressing diorama, tetapi harus diperiksa apakah dapat dipisah dan dipakai dalam arena permainan. Sumber: https://mint.gg/free-3d-models/indonesian-kampung-village
- Kampung Low-Poly Kit Free Sample — 6 props (pagar bambu, gentong, bangku, batu), gratis untuk penggunaan komersial; file dan lisensi harus disimpan bersama proyek. Sumber: https://reyhanfr.itch.io/kampung-low-poly-kit-free
- Base Bodies — 12 humanoid GLB, 65-bone skeleton, CC BY 4.0; hanya kandidat dasar tubuh. Perlu membuat pakaian/rambut dan memeriksa wajah serta deformasi. Sumber: https://vinish.dev/free-3d-models/base-bodies
- Animation Library — 143 klip humanoid GLB, CC BY 4.0; perlu seleksi clip satu per satu, dan tidak boleh menganggap tersedia animasi sepak bola spesifik tanpa verifikasi. Sumber: https://vinish.dev/free-3d-models/animation-library
- KinemIQ Free Game Animations — 35 klip GLB/FBX, CC0 1.0; kandidat locomotion, lompat, jatuh, bangkit, dan reaksi. Tidak menggantikan animasi sepak bola khusus. Sumber: https://github.com/Kinemiq/free-game-animations

Setiap aset yang akhirnya dipakai harus dicatat pada `ASSET_CREDITS.md` dengan nama, URL sumber, lisensi, tanggal pemeriksaan, file lokal, dan modifikasi yang dilakukan.
