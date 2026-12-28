# Membuka dan Menguji TARKAM SORE di Godot Editor

## Versi yang dipakai
- Godot **4.4.1**.
- Renderer proyek: **Compatibility**.
- Scene utama: `res://scenes/main.tscn`.
- File konfigurasi: `project.godot`.

## Mengambil source pengembangan
Gunakan ZIP branch pengembangan ini, bukan ZIP branch `main`:

https://github.com/firnandabagus01-hub/Game-desa-tarkam/archive/refs/heads/feat/realistic-player-textures-animation.zip

Ekstrak ZIP ke folder biasa. Pastikan file `project.godot` berada langsung di folder proyek, bukan satu tingkat di atas/bawahnya.

## Menjalankan di Godot Editor (PC/laptop)
1. Pasang dan buka Godot **4.4.1**.
2. Pada Project Manager, pilih **Import**.
3. Pilih file `project.godot` dari folder hasil ekstraksi.
4. Klik **Import & Edit**, lalu tunggu proses import selesai.
5. Tekan **F6** untuk menjalankan scene aktif, atau **F5** untuk menjalankan proyek dari Main Scene.
6. Jika diminta memilih main scene, pilih `scenes/main.tscn`.
7. Gunakan jendela game untuk mencoba menu, memulai pertandingan, gerakan pemain, bola, kamera, dan HUD.

Untuk menguji kontrol sentuh di desktop, gunakan input mouse/keyboard yang memang didukung oleh project. Pengujian mouse tidak menggantikan pengujian sentuh pada Android.

## Menjalankan di Godot Editor Android
Jika memakai Godot Editor Android, ekstrak folder proyek ke penyimpanan lokal yang dapat diakses editor, lalu import file `project.godot`. Editor Android memiliki batasan perangkat dan antarmuka; bila proses import atau menjalankan game tidak stabil, gunakan Godot 4.4.1 desktop untuk pemeriksaan editor, kemudian uji APK di perangkat Android.

## Checklist uji manual
- Menu utama terbuka dan tombol navigasi merespons.
- Pertandingan dapat dimulai dan pemain serta bola terlihat.
- Joystick menggerakkan pemain ke arah yang sesuai.
- Tombol sprint hanya mempercepat gerakan saat ditekan.
- Saat tim menguasai bola, tombol menyerang tampil: UMPAN, TEMBAK, TEROBOS, LAMBUNG, SKILL.
- Saat lawan menguasai bola, tombol bertahan tampil: TEKEL, PRESS, SAPU, GANTI, SLIDE.
- PRESS dan SPRINT berhenti saat tombol dilepas.
- Kamera dapat diputar dari area kosong kanan-atas dan zoom dapat diubah.
- Periksa animasi lari, operan, tembakan, sundulan, tekel, jatuh-pulih, dan respons kiper.
- Selesaikan satu pertandingan penuh dan periksa restart, skor, jeda, serta layar hasil.

## Status validasi
GitHub Actions telah berhasil melakukan import proyek, parse skrip, dan menjalankan scene utama secara headless. Ini bukan pengganti pemeriksaan visual dan input manual melalui Godot Editor. Belum ada klaim bahwa seluruh checklist manual di atas sudah lulus.
