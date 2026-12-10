# Roadmap & Checklist Aplikasi Jernih (Flutter / Android)

Dokumen ini dipakai untuk memantau progres proyek secara realistis. Alur inti yang ingin dicapai: pengguna memilih gambar blur atau berkompresi (foto, ilustrasi, atau dokumen bertulisan), model AI memperjelasnya di ponsel, pengguna membandingkan hasilnya, lalu menyimpan gambar yang lebih HD, tanpa biaya server.

## Status proyek saat ini

Fase 4 beralih dari pengolahan dasar ke peningkatan kualitas lokal: noise/ketajaman/kontras dapat disetel, preset Dokumen memakai nilai awal khusus, analisis blur memberi saran lokal, dan OCR ML Kit dapat membandingkan kata sumber/hasil. Evaluasi visual fixture nyata tetap terbuka.

Fase 1 selesai. Fase 0 dan Fase 2 parsial: ONNX Real-ESRGAN sudah menjalankan 2× nyata di HP fisik, tile/crop, pembatalan, cleanup, dan UI engine tersedia. Mesin TFLite belum ada, 4× dan ukuran memori lintas perangkat belum final, inferensi AI di isolate belum dibuktikan, dan kualitas visual masih perlu evaluasi visual luas.

- [x] README.md, ROADMAP.md, UI.md, dan AGENTS.md disusun (versi Flutter, target Android).
- [x] Nama aplikasi dan nama repository: `Jernih` / `Jernih-app` (dibawa dari versi web).
- [x] Application ID: `com.zilong.jernih`.
- [x] minSdk ditetapkan sementara ke API 26 (Android 8), mengikuti minimum awal paket TFLite.
- [ ] Paket ONNX Runtime untuk Flutter belum diverifikasi di perangkat; kandidat awal `flutter_onnxruntime 1.9.1` dipasang di Fase 1.
- [ ] Ukuran tile aman belum diputuskan lewat uji memori di ponsel.
- [ ] Cara distribusi belum dipilih (GitHub Releases, Play Store, atau keduanya).

## Keputusan arsitektur

- Semua pemrosesan di perangkat; tanpa backend, database server, dan login.
- Target platform: Android saja (iOS dan desktop di luar cakupan).
- Mesin kualitas: Real-ESRGAN general x4v3 ONNX lewat ONNX Runtime untuk Flutter (CPU/XNNPACK; NNAPI bila stabil).
- Mode Cepat: model ESRGAN ringan format TFLite lewat `tflite_flutter` (GPU delegate bila stabil). Model TFJS dari UpscalerJS tidak bisa dipakai langsung; perlu model TFLite lain atau konversi dengan memeriksa lisensi.
- Cadangan tanpa AI: Lanczos + unsharp mask dengan paket `image`.
- Pemrosesan di `Isolate` agar UI tidak membeku.
- Urutan proses: pra-proses → tile → model → gabung → pasca-proses → bandingkan.

## Alur kerja yang ingin dicapai

1. Pengguna memilih gambar dari galeri, kamera, atau menu Bagikan.
2. Aplikasi memeriksa ukuran dan format, lalu menyarankan preset dan skala.
3. Gambar dipotong menjadi tile dan diproses model di isolate.
4. Tile digabung menjadi gambar hasil.
5. Pengguna membandingkan sebelum/sesudah, terutama bagian teks dan wajah.
6. Pengguna menyimpan hasil ke galeri (PNG/JPG/WebP) atau membagikannya.

Jika salah satu langkah di atas belum jalan, aplikasi belum terasa sebagai upscaler yang nyata.

## Fase 0: Validasi teknologi (spike)
- [x] Jalankan proyek Flutter pada ponsel Android fisik `2201117PG` (Android 13/API 33).
- [x] Siapkan fixture sintetis foto buram, ilustrasi, dan dokumen bertulisan dengan kompresi JPEG; dibuat lokal, tanpa data pribadi.
- [x] Salin `realesr-general-x4v3.onnx` ke `assets/models` dan verifikasi SHA-256 cocok: `09b757...76fa4`.
- [ ] Jalankan Real-ESRGAN ONNX pada ketiga fixture: jalur 360×640 sudah berhasil di HP; fixture lengkap dan pengukuran ketiga bentuk belum tuntas.
- [ ] Coba NNAPI (atau akselerator lain) dan catat apakah hasilnya benar dan lebih cepat; jangan dipakai bila hasil salah atau tidak stabil.
- [ ] Pastikan inferensi bisa berjalan di background isolate; jika plugin hanya jalan di isolate utama atau lewat platform channel, putuskan pendekatan alternatif (misalnya menjalankan di sisi native).
- [ ] Cari atau konversi model TFLite ringan untuk mode Cepat, periksa lisensinya, lalu uji dengan `tflite_flutter`.
- [ ] Ukur waktu dan memori pada minimal satu ponsel kelas menengah dan satu kelas bawah bila ada (Android Studio Profiler / `adb shell dumpsys meminfo`).
- [ ] Bandingkan hasil secara visual; waspadai teks kecil yang rusak. Hasil upscale bukan sumber akurat untuk dokumen.
- [ ] Ukur ukuran APK per ABI dengan pustaka native ONNX Runtime.
- [ ] Tetapkan tile final: tile 128+padding 12 untuk paritas web telah dipakai, tetapi pengujian memori edge dan 4× masih terbuka.
- [ ] Konfirmasi akhir mesin utama dan mesin cepat: ONNX Quality teruji, mesin Cepat TFLite belum tersedia.

### Catatan acuan dari versi web (bukan hasil Android)

- Kandidat ONNX: `realesr-general-x4v3.onnx`, 4,871,181 byte. Sumber: Hugging Face `Heliosoph/realesrgan-onnx`, commit `488e5dda07333179f229a6205d92135eea4c25e9`. SHA-256: `09b757accd747d7e423c1d352b3e8f23e77cc5742d04bae958d4eb8082b76fa4`. Model card menyatakan turunan Real-ESRGAN upstream dan lisensi BSD-3-Clause; file ONNX adalah konversi pihak ketiga, bukan rilis ONNX resmi upstream. Hugging Face melaporkan pemindaian VirusTotal 0/76 deteksi.
- Pada versi web, tile ONNX inti 128 px + padding 12 px dan batas hasil 32 megapiksel dipakai. Angka ini hanya titik awal; ponsel punya batas memori berbeda dan harus diukur ulang.
- Pada uji web, teks kecil sintetis rusak pada kedua model, khususnya ONNX. Ekspektasi yang sama berlaku di Android.
- Pada uji web, OCR tidak cukup andal untuk memvalidasi isi sertifikat. ML Kit perlu dievaluasi sendiri, dan hasilnya tidak boleh diklaim sebagai validasi isi.
- Jalur CPU TensorFlow.js pernah sangat lambat pada web; jangan berasumsi CPU di Android cukup cepat untuk mode Cepat tanpa pengukuran.

## Fase 1: Persiapan & konfigurasi awal
- [x] Buat proyek Flutter (`flutter create`) dengan Application ID `com.zilong.jernih`, platform Android saja.
- [x] Siapkan `.gitignore` (termasuk `*.jks`, `key.properties`, `.env`), `analysis_options.yaml`, dan lint (`flutter_lints`).
- [x] Pasang dependensi dasar (Riverpod, kandidat ONNX Runtime `flutter_onnxruntime`, `tflite_flutter`, `image`, `image_picker`, `gal`, `share_plus`).
- [x] Tetapkan sumber model ter-bundle di `assets/models`; model nyata belum tersedia.
- [x] Siapkan tema Material 3 dan struktur folder awal sesuai README.

## Fase 2: Mesin pemrosesan
- [x] Antarmuka mesin (`engines/`): menerima gambar, skala, mode, dan callback progres; mengembalikan hasil yang dapat dibatalkan.
- [x] Mesin ONNX Real-ESRGAN terhubung pada Android, memuat model, tile 128+padding 12, XNNPACK/CPU fallback, dan pasca-ketajaman; kualitas akhir tetap perlu evaluasi visual lebih luas.
- [ ] Mesin Cepat TFLite: belum ada model `.tflite` terverifikasi dan lisensinya.
- [x] Mesin klasik (convolution + resizing) sebagai cadangan akhir; diuji dengan upscale 2x sintetis.
- [x] Pemrosesan tile dengan tile 128 px dan padding awal 12 px; pembentukan plan dan padding telah diuji.
- [ ] Inferensi AI di isolate; ONNX saat ini berjalan di jalur utama platform-channel. UI tetap lancar belum dibuktikan pada proses 4× dan gambar besar.
- [x] Runner isolate dan pembatalan lokal telah ditambahkan serta diuji untuk fallback klasik.
- [x] Bersihkan input/output/tensor dan sesi ONNX per tile dan setelah selesai; canvas dan Float32 tile masih perlu pengujian memori lanjutan.
- [ ] Batas ukuran input dan batas megapiksel hasil (ditetapkan dari uji perangkat) dengan pesan yang jelas.
- [x] Pilihan mesin UI dan nama engine pada hasil tersedia; pemilihan otomatis berbasis kemampuan/performa belum tersedia.
- [ ] Penanganan format tidak didukung, gambar rusak, hasil terlalu besar, kegagalan mesin, kehabisan memori, dan kegagalan ekspor.
- [x] EXIF orientation dibakar sebelum Classic/ONNX memproses; semua 1–8 perlu diuji pada foto nyata.
- [ ] Uji di ponsel fisik: 2× berhasil dengan ONNX, 4×, mode Cepat, pembatalan fisik, penyimpanan, dan edge tile masih terbuka.

## Fase 3: Frontend (UI Flutter)
- [x] Layout dasar halaman utama (empty, siap, memproses, hasil) dengan fallback klasik yang nyata.
- [ ] Pilih gambar: galeri dan kamera terimplementasi; menu Bagikan Android belum tersedia.
- [x] Panel pengaturan: preset (Foto, Dokumen, Ilustrasi) dan skala 2×/4× tersedia; mode Cepat/Kualitas menunggu model final.
- [x] Tampilan progres dan tombol batal untuk proses isolate telah terhubung ke fallback klasik.
- [x] CompareSlider geser + zoom telah ditambahkan; validasi widget lulus dan interaksi fisik perlu diuji di scrcpy.
- [x] Simpan PNG/JPG/WebP ke galeri dan Bagikan telah ditambahkan; perlu diuji di Android fisik.
- [x] Banner peringatan untuk mode Dokumen: teks kecil bisa salah ditebak.
- [x] Loading saat membaca gambar, empty state, dan pesan error.
- [ ] Tampilan adaptif untuk ponsel dan tablet, portrait dan landscape; live view HP portrait sudah diverifikasi.
- [x] Snackbar/toast untuk gambar yang berhasil dimuat atau disimpan.
- [x] Info dimensi dan ukuran file sebelum/sesudah.
- [x] Rotasi gambar 90° kiri/kanan sebelum pemrosesan dokumen.
- [x] Konfirmasi saat pengguna menekan Kembali ketika proses masih berjalan.

## Fase 4: Peningkatan kualitas
- [x] Pra-proses opsional untuk mengurangi noise/artefak ringan; dapat mengurangi detail halus.
- [x] Pasca-proses ketajaman dan kontras dengan slider, dijalankan di isolate.
- [x] Nilai awal preset Dokumen lebih menekankan reduksi noise, ketajaman, dan kontras; model upscale tetap model umum.
- [ ] Evaluasi visual pada fixture dokumen sintetis dan satu contoh dokumen nyata yang aman dipakai (tanpa data pribadi).
- [x] OCR lokal (ML Kit) membandingkan teks sumber dan hasil serta menyorot kata yang berbeda setelah penyelarasan.
- [ ] Evaluasi OCR pada fixture; catat bahwa OCR bukan validasi isi dokumen.
- [x] Analisis gambar lokal: perkiraan blur dan saran preset serta skala.

## Fase 5: Performa & kemudahan Android
- [ ] Jaga layar tetap menyala saat memproses (`wakelock_plus`) atau tangani proses di latar belakang.
- [ ] Foreground service/notifikasi progres untuk proses panjang (jika diperlukan hasil uji).
- [ ] Antrean batch dan ekspor ZIP.
- [ ] Riwayat lokal dengan tombol hapus semua.
- [ ] Restorasi wajah (setelah lisensi diperiksa).
- [ ] Mode gelap dan terang mengikuti sistem.
- [ ] Optimasi ukuran APK (split per ABI, App Bundle).

## Fase 6: Finishing & rilis
- [ ] Tes alur: pilih, proses, bandingkan, simpan.
- [ ] Uji di beberapa ponsel dan versi Android (kelas bawah, menengah, atas).
- [ ] Uji tampilan di berbagai ukuran dan kepadatan layar, serta TalkBack dasar.
- [ ] Verifikasi tidak ada secret, keystore, atau dokumen pribadi di repository.
- [ ] Siapkan keystore penandatanganan di luar repository.
- [ ] Build rilis dan unggah ke GitHub Releases (atau Play Store bila dipilih).
- [ ] Lengkapi README dengan cara pakai dan batasan.

## Prioritas

### P0 (wajib untuk MVP)
- [ ] Satu model memperjelas satu gambar dari ujung ke ujung di ponsel fisik.
- [ ] Tile, progres, dan batal berfungsi.
- [ ] Slider sebelum/sesudah dan simpan ke galeri.
- [ ] Error handling dan loading state yang konsisten.

### P1 (penting setelah MVP)
- [ ] Mesin Cepat dan cadangan klasik.
- [ ] Preset Foto, Dokumen, Ilustrasi.
- [ ] Pra/pasca-proses.
- [ ] Rilis APK gratis.

### P2 (fitur lanjutan)
- [ ] Analisis gambar lokal.
- [ ] Pemeriksa teks (OCR).
- [ ] Batch, riwayat lokal, notifikasi progres.
- [ ] Restorasi wajah.
- [ ] Mode gelap.

## Gap kritis yang perlu diselesaikan

1. Paket ONNX Runtime untuk Flutter: kematangan, dukungan Android, dan apakah bisa jalan di background isolate.
2. Model TFLite ringan untuk mode Cepat: ketersediaan, kualitas, dan lisensi.
3. Batas memori dan kecepatan di ponsel kelas bawah; ukuran tile dan batas gambar.
4. Ukuran APK akibat pustaka native dan model.
5. Ekspektasi pengguna: AI menebak detail; teks kecil, nomor, tanda tangan, dan wajah bisa salah.
6. Privasi: gambar tidak boleh terkirim ke mana pun tanpa persetujuan eksplisit, dan fixture tidak boleh berisi data pribadi.
7. Perilaku Android terhadap proses panjang di latar belakang.

## Catatan pembaruan

Setiap kali satu item selesai, centang di sini dan perbarui bagian "Status proyek saat ini". Jika tampilan berubah, perbarui `UI.md`.

Fase 2 belum ditutup: masih terbuka mesin Cepat TFLite, isolate ONNX, pemilihan mesin otomatis, uji 4×, edge tile, memori lintas perangkat, dan penanganan OOM/kegagalan lengkap.
