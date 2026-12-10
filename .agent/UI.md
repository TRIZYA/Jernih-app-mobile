# Panduan UI & Alur Pengguna Aplikasi Jernih (Flutter / Android)

Dokumen ini menjelaskan bagaimana UI seharusnya merepresentasikan alur memperjelas gambar, bukan sekadar tombol pilih dan simpan. Fokusnya membuat pengguna cepat paham: gambar apa yang diproses, berapa lama lagi, seberapa besar perbedaannya, dan seberapa bisa dipercaya hasilnya.

## Prinsip desain utama

1. Aksi utama (pilih gambar) harus langsung terlihat dan cepat dilakukan dengan satu tangan.
2. Hasil harus bisa dinilai dengan mata: perbandingan sebelum/sesudah selalu tersedia.
3. Proses yang lama harus transparan: progres, estimasi waktu, dan tombol batal.
4. Default masuk akal; opsi lanjutan disembunyikan dulu.
5. Jujur soal batas AI: detail hasil adalah tebakan, terutama pada teks kecil dan wajah.
6. Privasi terlihat jelas: gambar diproses di perangkat dan tidak diunggah.
7. Ponsel adalah target utama (portrait lebih dulu); landscape dan tablet harus tetap rapi.
8. Layout bersih dan konsisten, tanpa dekorasi yang tidak membantu menilai gambar.
9. Ikuti konvensi Android: Material 3, tombol Kembali sistem, menu Bagikan, dan Photo Picker.

## Status implementasi UI saat ini

Fase 4 menambahkan analisis blur lokal, nilai awal preset, slider noise/ketajaman/kontras, serta pembanding kata OCR pada layar hasil. OCR disajikan sebagai perbandingan lokal, bukan validasi akurasi isi.

CompareSlider memperbesar foto (bukan kontainer) sesuai rasio aslinya, dengan kontrol +/- dan persentase zoom. Foto dipusatkan di viewport tetap dan pan dibatasi agar gambar tidak lepas dari viewport; saat zoom aktif, gulir halaman hasil dikunci. Garis pembanding ikut transformasi foto, dan slider bawah mengatur posisinya.
Gagang pembanding berukuran tetap 24×32 dp dan berada di luar transformasi zoom agar tidak membesar bersama foto.

Fase 1 menyediakan scaffold Android dan tema Material 3. Fase 2 menyediakan engine klasik, tiling, isolate runner, dan pembatalan. Fase 3 kini memiliki empat keadaan workspace, pemilihan galeri/kamera, preset 2×/4×, progres/batal, rotasi dokumen, konfirmasi Kembali, loading/error, CompareSlider geser+zoom, ekspor PNG/JPG/WebP, dan menu Bagikan. Live view HP telah memverifikasi layar kosong; pemilihan gambar, proses, penyimpanan, berbagi, dan kontrol slider masih perlu diuji interaktif di scrcpy. ONNX/TFLite belum dinyatakan lulus sampai diuji pada HP fisik.

## 1. Layar utama (Workspace)

Satu layar dengan tiga keadaan: kosong, memproses, dan hasil.

**Keadaan kosong**
- Area besar di tengah dengan tombol "Pilih dari galeri" dan "Ambil foto".
- Teks singkat: format didukung (JPG, PNG, WebP), batas ukuran, dan catatan "diproses di perangkatmu".
- Aplikasi juga muncul di menu Bagikan Android untuk gambar.

**Keadaan siap**
- Pratinjau gambar asli dengan dimensi dan ukuran file.
- Panel pengaturan (bottom sheet atau bagian di bawah pratinjau) dan tombol utama "Perjelas gambar" yang menonjol dan mudah dijangkau ibu jari.
- Perkiraan dimensi hasil, misalnya `700 × 520 → 2800 × 2080`.
- Hasil di atas batas megapiksel menonaktifkan tombol proses dan menjelaskan cara mengatasinya (batas ditetapkan dari uji perangkat).

**Keadaan memproses**
- Bar progres dengan persentase, jumlah tile (misalnya `12 / 36`), dan estimasi sisa waktu.
- Tombol "Batal" yang selalu terlihat.
- Pengaturan dinonaktifkan selama proses.
- Tombol Kembali saat proses berjalan menampilkan dialog konfirmasi.
- Layar dijaga tetap menyala selama proses (jika diputuskan di roadmap).

**Keadaan hasil**
- Slider sebelum/sesudah dengan zoom (cubit) dan geser langsung di pratinjau yang tersinkron; tombol Reset mengembalikan zoom, geser, dan slider ke posisi tengah.
- Info dimensi dan ukuran file sebelum dan sesudah.
- Tombol "Simpan" dengan pilihan format dan kualitas, serta "Bagikan", "Proses ulang", dan "Gambar baru".
- Untuk preset Dokumen: banner "Teks kecil, nomor, dan tanda tangan bisa salah ditebak. Periksa dengan dokumen asli."

## 2. Panel pengaturan

- **Preset:** Foto, Dokumen/Teks, Ilustrasi/Anime. Preset memberi nilai awal pra/pasca-proses; model upscale umum tetap sama.
- **Kualitas:** Cepat (TFLite) atau Kualitas (Real-ESRGAN ONNX). Tampilkan keterangan kecepatan dan kebutuhan perangkat.
- **Skala:** 2x atau 4x.
- **Peningkatan kualitas:** pengurangan noise/artefak ringan, ketajaman, dan kontras dengan slider.
- **OCR lokal:** bandingkan kata sumber dan hasil; berjalan di perangkat. Hasil OCR tidak menjamin isi akurat.
- **Saran otomatis (lokal):** perkiraan tingkat blur serta saran preset dan skala; ditandai sebagai saran.
- Indikator mesin yang dipakai: ONNX (CPU/NNAPI), TFLite, atau cadangan klasik.

## 3. Kondisi khusus

- Gambar terlalu besar: peringatan dengan opsi "Perkecil dulu" atau "Pakai skala lebih kecil".
- Format tidak didukung atau file rusak: pesan jelas dan ajakan memilih file lain.
- Akselerator (NNAPI/GPU) gagal atau tidak tersedia: otomatis pakai CPU dan beri tahu bahwa prosesnya lebih lambat, atau tawarkan mode Cepat.
- Semua mesin AI gagal: tawarkan mode cadangan (Lanczos + sharpen) dengan label jelas bahwa kualitasnya lebih rendah.
- Kehabisan memori: pesan jelas, lalu usulkan skala atau mode lebih ringan.
- Proses dibatalkan atau aplikasi dimatikan sistem: kembali ke keadaan siap tanpa kehilangan gambar asli.
- Gagal menyimpan: tampilkan alasan dan tombol "Coba lagi" atau "Bagikan saja".
- Pemeriksa teks (jika ada): tampilkan daftar bagian teks yang berubah antara asli dan hasil.

## 4. Antrean batch (P2)

- Daftar gambar dengan miniatur, status (menunggu, memproses, selesai, gagal), dan progres.
- Aksi: hapus dari antrean, coba lagi, simpan semua atau ekspor ZIP.

## 5. Riwayat lokal (P2)

- Grid hasil sebelumnya yang disimpan di perangkat.
- Teks jelas bahwa riwayat hanya ada di perangkat ini, plus tombol "Hapus semua" dengan dialog konfirmasi.

## 6. Pengaturan dan bantuan

- Preferensi bawaan (preset, skala, format simpan).
- Penjelasan jujur: AI menambahkan detail yang masuk akal, bukan memulihkan detail asli.
- Informasi privasi: gambar tidak diunggah ke mana pun.
- Tentang aplikasi: versi, lisensi model dan pustaka.

## 7. Alur UI yang disarankan

### Dari pilih ke simpan
1. Pengguna memilih gambar atau membagikannya ke Jernih.
2. Sistem menampilkan pratinjau, dimensi, dan estimasi hasil.
3. Pengguna memilih preset dan skala (atau memakai default/saran).
4. Pengguna mengetuk "Perjelas gambar" dan melihat progres.
5. Hasil muncul di slider sebelum/sesudah.
6. Pengguna memeriksa bagian penting (teks, wajah), menyesuaikan sharpen bila perlu, lalu menyimpan.

### Saat ada masalah
- Proses gagal: tampilkan alasan terakhir dan tombol "Coba lagi" atau "Pakai mode lebih ringan".
- Pengguna menekan Kembali saat memproses: tampilkan konfirmasi.

## 8. Struktur komponen yang disarankan

```text
lib/
├── core/
│   ├── theme/              # ThemeData Material 3, warna status
│   └── utils/              # format ukuran file dan dimensi
├── features/
│   ├── workspace/
│   │   ├── workspace_page.dart
│   │   ├── widgets/        # empty_view, settings_sheet, progress_panel, result_panel
│   ├── compare/
│   │   └── compare_slider.dart
│   ├── ocr/
│   └── about/
├── engines/
│   ├── upscale_engine.dart
│   ├── onnx_engine.dart
│   ├── tflite_engine.dart
│   └── classic_engine.dart
├── processing/
│   ├── tiling.dart
│   └── isolate_runner.dart
├── providers/              # Riverpod: upscaler, settings, image file
├── app.dart
└── main.dart
```

## 9. Prinsip visual yang harus dijaga

- Latar netral agar warna gambar tidak terdistorsi saat dinilai.
- Slider sebelum/sesudah punya gagang besar, label "Asli" dan "Hasil", dan bisa digeser dengan sentuhan maupun TalkBack/keyboard.
- Warna status: hijau untuk selesai, netral untuk proses, kuning untuk peringatan, merah untuk gagal. Jangan mengandalkan warna saja; sertakan ikon atau teks.
- Dimensi ditulis konsisten (`1024 × 768 px`), ukuran file memakai KB atau MB dengan satu desimal.
- Gambar besar tidak boleh melebarkan layar; pratinjau di-zoom di dalam `InteractiveViewer` sendiri.
- Tombol aksi memakai ikon bermakna plus label teks.
- Konfirmasi untuk aksi destruktif (hapus riwayat).
- Area sentuh minimal 48 dp.
- Hormati pengaturan "hapus animasi" sistem (`MediaQuery.disableAnimations`).
- Beri label `Semantics` pada elemen penting agar TalkBack dapat membacanya.
- Dukung mode gelap dan terang mengikuti sistem, dengan latar area pratinjau tetap netral.
- Dukung layar dengan notch dan navigasi gestur (`SafeArea`).

## 10. Backlog UI prioritas berikutnya

### Prioritas P0
- [x] Layar kosong dan pratinjau gambar.
- [x] Panel pengaturan dasar (preset, skala).
- [x] Progres dengan tombol batal.
- [ ] Slider sebelum/sesudah interaktif dan tombol simpan; implementasi tersedia, verifikasi fisik bersambung.
- [x] Loading, empty, dan error state.

### Prioritas P1
- [ ] Pilihan Cepat/Kualitas.
- [ ] Indikator mesin.
- [ ] Banner peringatan mode Dokumen.
- [ ] Zoom dan geser tersinkron pada slider.
- [ ] Pengurangan noise/artefak ringan dan slider sharpen/kontras.
- [ ] Peringatan ukuran gambar, mode cadangan, dan konfirmasi saat Kembali.
- [ ] Tombol Bagikan.

### Prioritas P2
- [ ] Saran otomatis lokal.
- [ ] Pemeriksa teks (OCR).
- [ ] Batch dan ekspor ZIP.
- [ ] Riwayat lokal.
- [ ] Mode gelap manual.
- [ ] Notifikasi progres.

## 11. Kesimpulan

UI yang baik untuk image restorer berpusat pada dua pertanyaan: "Apakah hasilnya benar-benar lebih jelas?" dan "Seberapa jauh saya bisa mempercayainya?" Slider perbandingan, progres yang jujur, peringatan pada teks dan wajah, serta penyimpanan yang mudah harus menjawabnya dengan cepat.
