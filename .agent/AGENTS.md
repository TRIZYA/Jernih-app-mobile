# AGENTS.md — Aplikasi Android Image Restorer & Upscaler (Flutter)

## 1. Project Overview

Aplikasi Android (Flutter + Dart) untuk memperjelas gambar blur, beresolusi kecil, atau berartefak kompresi (foto, ilustrasi, dan dokumen bertulisan) memakai model AI yang berjalan di perangkat pengguna. Tidak ada backend, database server, maupun login pada MVP; tujuannya proyek ini bisa dibuat dan dibagikan gratis.

Project masih pada tahap awal. Prioritaskan alur inti yang berfungsi dari ujung ke ujung (pilih, proses, bandingkan, simpan) sebelum menambah fitur lain, dan jangan membangun ulang arsitektur yang sudah berjalan.

Prinsip kerja utama:

**Inspect → Plan → Implement → Run → Preview → Evaluate → Refine → Verify**

Agent harus memeriksa hasil perubahan secara langsung di emulator atau perangkat Android jika alatnya tersedia, lalu memperbaiki lagi apabila hasilnya belum sesuai.

## 2. Project Structure

Struktur yang direncanakan (periksa struktur aktual sebelum membuat asumsi):

```text
Jernih-app/
├── .agent/
│   └── AGENTS.md
├── android/
├── assets/
│   └── models/              # model ONNX dan TFLite
├── lib/
│   ├── core/                # tema, util format
│   ├── features/            # workspace, compare, ocr, about
│   ├── engines/             # upscale_engine.dart, onnx_engine.dart, tflite_engine.dart, classic_engine.dart
│   ├── processing/          # tiling, isolate runner, pra/pasca-proses
│   ├── providers/           # Riverpod
│   ├── app.dart
│   └── main.dart
├── test/
│   └── fixtures/            # gambar uji sintetis, tanpa data pribadi
├── integration_test/
├── pubspec.yaml
├── analysis_options.yaml
├── .gitignore
├── README.md
├── ROADMAP.md
└── UI.md
```

Folder root adalah area kerja aktif. Struktur dapat berkembang sesuai kebutuhan fitur, tetapi perubahan penting harus dicek ulang sebelum dibuat asumsi.

## 3. Tech Stack

- Framework: Flutter (stable) + Dart; target Android saja
- UI: Material 3
- State management: Riverpod
- Mesin kualitas: Real-ESRGAN general x4v3 berformat ONNX lewat ONNX Runtime untuk Flutter (CPU/XNNPACK; NNAPI hanya bila terbukti stabil dan benar)
- Mesin cepat: model ESRGAN ringan berformat TFLite lewat `tflite_flutter`
- Cadangan tanpa AI: Lanczos + unsharp mask dengan paket `image`
- Pemrosesan: `Isolate` Dart
- OCR (opsional): `google_mlkit_text_recognition`
- Pilih/simpan/bagikan: `image_picker`, `gal`, `share_plus`
- Penyimpanan: tidak ada server; opsional database lokal untuk riwayat
- Distribusi: APK/AAB lewat GitHub Releases (gratis) atau Play Store (butuh biaya pendaftaran satu kali)

Jangan menambahkan backend, database server, layanan cloud, analytics, atau dependensi baru tanpa kebutuhan yang jelas. Proyek ini sengaja tanpa backend demi biaya nol. Versi dan kompatibilitas paket harus diperiksa di pub.dev sebelum dipasang; jangan menebak API paket dari ingatan.

## 4. Key Commands

Jalankan dari root project. Periksa `pubspec.yaml` terlebih dahulu dan jalankan hanya perintah yang relevan.

```bash
flutter pub get
flutter devices
flutter run
flutter analyze
flutter test
```

Perintah lain: `flutter test integration_test` (perlu perangkat/emulator), `dart format .`, dan `flutter build apk --split-per-abi` untuk rilis. Jangan mengganti toolchain hanya untuk memenuhi instruksi ini.

## 5. Mandatory Live Preview Workflow

### 5.1 Keep the App Running

- Periksa apakah `flutter run` sudah berjalan dan perangkat/emulator terhubung (`flutter devices`, `adb devices`) sebelum memulai yang baru.
- Pertahankan sesi tetap berjalan dan manfaatkan hot reload (`r`); gunakan hot restart (`R`) atau jalankan ulang hanya bila perubahan memerlukannya (misalnya perubahan native, aset, atau dependensi).
- Periksa pesan error dan log di terminal setelah setiap perubahan.

### 5.2 Required Edit–Preview–Refine Loop

Setelah setiap perubahan UI yang bermakna:

1. Simpan perubahan dan lakukan hot reload.
2. Buka layar terkait di emulator atau perangkat.
3. Amati tampilan dan perilaku yang sebenarnya.
4. Identifikasi layout rusak (overflow), elemen tidak konsisten, interaksi gagal, atau hasil proses yang tidak sesuai.
5. Perbaiki, lalu periksa ulang hasilnya.
6. Ulangi sampai acceptance criteria terpenuhi atau ditemukan hambatan yang harus dilaporkan.

Jangan menunggu seluruh pekerjaan selesai untuk pertama kali menjalankan aplikasi. Jangan menyatakan selesai hanya karena `flutter analyze` bersih.

### 5.3 What Must Be Inspected

- Kesesuaian dengan panduan di `UI.md` (alur, komponen, warna status, format dimensi dan ukuran file).
- Layout, navigasi, dan konsistensi warna, tipografi, jarak, serta ikon.
- Pilih gambar (galeri, kamera, menu Bagikan), validasi format dan ukuran.
- Progres, tombol batal, dan hasil akhir pada slider sebelum/sesudah.
- Kualitas hasil: bandingkan gambar asli dan hasil secara visual; periksa sambungan tile, artefak, halo di tepi huruf, dan warna.
- Pada preset Dokumen: periksa apakah karakter berubah atau muncul huruf palsu.
- Loading, empty, dan error state.
- Ukuran layar ponsel dan tablet, portrait dan landscape, serta mode gelap/terang.
- Overflow layout (garis kuning-hitam), elemen terpotong, dan area sentuh minimal 48 dp.
- Log (`flutter logs` / `adb logcat`), penggunaan memori, dan error dari plugin native.

### 5.3.1 Pembuktian inspeksi aplikasi (tugas pertama)

- Jangan mengubah kode terlebih dahulu.
- Pastikan aplikasi berjalan di emulator atau perangkat.
- Ambil screenshot aktual (misalnya `adb exec-out screencap -p > screenshot.png`) atau lewat tool yang tersedia.
- Periksa screenshot secara visual dan laporkan tiga temuan konkret yang benar-benar terlihat.
- Jangan menganalisis kode widget sebagai pengganti screenshot.
- Jika tidak ada tool untuk menjalankan aplikasi atau melihat screenshot, katakan dengan jelas bahwa visual inspection belum bisa dilakukan.
- Setelah terbukti, gunakan workflow screenshot → edit → screenshot ulang untuk semua perubahan UI berikutnya.

### 5.4 Never Fake Visual Verification

Jika agent tidak memiliki emulator, perangkat, atau alat live preview:

- Jangan mengaku sudah melihat tampilan aplikasi atau kualitas gambar.
- Lakukan pemeriksaan kode dan tes yang tersedia (`flutter analyze`, `flutter test`).
- Laporkan bahwa verifikasi visual belum dilakukan dan jelaskan cara pengguna menjalankannya.
- Jangan menganggap screenshot lama sebagai bukti perubahan terbaru sudah benar.
- Jangan mengklaim performa atau memori di ponsel nyata dari hasil emulator.

## 6. Avoid Repeated Builds

**Jangan menjalankan build rilis (`flutter build apk/appbundle`) setiap kali selesai mengedit kode.**

- Gunakan `flutter run` dengan hot reload.
- Gunakan test atau pemeriksaan terarah, bukan build berulang.

Build rilis dilakukan pada tahap akhir, saat diminta pengguna, atau ketika masalah hanya bisa diverifikasi lewat build (misalnya ukuran APK, ProGuard/R8, atau performa mode release). Build yang gagal harus dianalisis dan diulang setelah diperbaiki. Ukur performa pemrosesan pada mode `--profile` atau `--release`, bukan debug.

## 7. Architecture and Coding Rules

### Flutter / Dart

- Ikuti pola yang sudah ada; gunakan Dart dengan null safety dan ikuti `analysis_options.yaml`.
- Gunakan widget yang sudah ada jika sesuai dan hindari duplikasi logika; pecah widget besar menjadi widget kecil dengan `const` bila memungkinkan.
- Pisahkan tanggung jawab UI, state (provider), mesin, dan pemrosesan.
- Jangan mencampur logika pemrosesan dengan widget; letakkan di `engines/`, `processing/`, dan provider.
- Jangan memakai `BuildContext` setelah `await` tanpa memeriksa `mounted`.
- Gunakan state loading, empty, dan error yang konsisten.
- Ikuti `UI.md`; perbarui dokumen itu bila tampilan berubah.
- Jangan menjalankan pekerjaan berat di isolate utama.

### Mesin pemrosesan

- Semua mesin memakai antarmuka yang sama (gambar, skala, opsi, progres, sinyal batal) agar mudah ditukar.
- Jalankan inferensi dan pengolahan gambar berat di isolate agar UI tidak membeku. Periksa apakah plugin bisa dipanggil dari background isolate (butuh `RootIsolateToken`/`BackgroundIsolateBinaryMessenger` untuk platform channel); jika tidak, cari pendekatan lain dan catat di bagian 17.
- Proses gambar per tile dengan padding; jangan memproses gambar besar sekaligus.
- Bebaskan memori: lepaskan sesi, tensor, dan buffer yang tidak dipakai; hindari menyalin `Uint8List`/`Float32List` besar tanpa perlu.
- Sediakan pembatalan yang benar-benar menghentikan pemrosesan (hentikan isolate atau cek sinyal batal antar-tile), bukan hanya menyembunyikan progres.
- Deteksi kemampuan perangkat dan pilih mesin: ONNX dengan akselerator yang terbukti benar, lalu ONNX CPU, lalu mesin Cepat, lalu cadangan klasik. Tampilkan mesin yang dipakai di UI.
- Akselerator (NNAPI/GPU delegate) bisa menghasilkan output salah atau crash pada perangkat tertentu; verifikasi hasilnya terhadap CPU dan sediakan jalur kembali ke CPU.
- Tetapkan batas ukuran input dan hasil yang aman dari pengukuran di ponsel fisik dan beri pesan jelas jika terlampaui.
- Jangan menyimulasikan hasil. Jika model belum terintegrasi, katakan belum terintegrasi.

### Kejujuran hasil (penting)

- AI menebak detail; jangan menjanjikan "memulihkan detail asli".
- Pada preset Dokumen, tampilkan peringatan bahwa teks kecil, nomor, dan tanda tangan bisa salah ditebak, dan jangan memposisikan hasil sebagai pengganti dokumen asli.
- Jangan menambahkan fitur yang mengubah isi dokumen secara sengaja (misalnya mengisi karakter yang hilang) tanpa pelabelan jelas.

### Pemrosesan gambar

- Hormati orientasi EXIF dan ruang warna dasar saat membaca dan menyimpan.
- Simpan PNG sebagai lossless, JPG dan WebP dengan kontrol kualitas.
- Jangan mengubah gambar asli pengguna; selalu bekerja pada salinan.
- Simpan ke galeri lewat MediaStore (paket `gal`) dan jangan meminta izin penyimpanan luas jika tidak diperlukan.

## 8. Model dan Distribusi

- Model disimpan di `assets/models` dan ikut ter-bundle. Catat sumber, versi, ukuran, hash SHA-256, dan lisensi tiap model di bagian 17.
- Periksa lisensi setiap model dan pustaka sebelum dipakai atau dikemas. Model wajah tertentu punya batasan penggunaan komersial.
- Pakai sumber file model yang dapat dipercaya; verifikasi hash saat menyalin model ke repository.
- Perhatikan ukuran APK: pustaka native ONNX Runtime dan model menambah ukuran per ABI; gunakan `--split-per-abi` atau App Bundle.
- Jangan commit file model yang sangat besar tanpa memeriksa batas repository (pertimbangkan Git LFS atau Releases).
- Jangan menambahkan layanan berbayar atau yang memerlukan kartu kredit tanpa persetujuan pengguna.

## 9. Privasi

- Gambar pengguna diproses di perangkat dan tidak boleh diunggah ke server mana pun secara default.
- Jangan menambahkan analytics, crash reporting yang menyertakan gambar, logging isi gambar, atau pelacakan.
- Riwayat lokal (bila ada) hanya di penyimpanan privat aplikasi dan harus bisa dihapus semua oleh pengguna.
- Jangan mencatat path atau isi gambar pengguna ke log rilis.
- UI harus menyatakan jelas bahwa gambar diproses di perangkat.
- Minta izin Android seminimal mungkin (Photo Picker tidak butuh izin penyimpanan; kamera hanya bila fitur ambil foto ada).
- Jangan commit dokumen atau foto pribadi (piagam, KTP, wajah orang) sebagai fixture. Gunakan gambar sintetis atau yang bebas hak dan bebas data pribadi.

## 10. Fitur Saran / Analisis Gambar

- Analisis gambar (perkiraan blur, saran preset dan skala) berjalan lokal di perangkat.
- Puter.js dari versi web tidak dipakai di Flutter. Jangan menambahkan layanan AI cloud tanpa persetujuan pengguna proyek dan persetujuan eksplisit pengguna aplikasi sebelum gambar dikirim.
- Fitur inti harus tetap berfungsi tanpa saran.
- Tandai jelas hasil analisis di UI sebagai saran, bukan fakta.

## 11. Priority Features

Gunakan `ROADMAP.md` dan permintaan terbaru pengguna untuk menentukan prioritas. Daftar di bawah hanyalah ringkasan; `ROADMAP.md` adalah rujukan utama.

1. Spike: jalankan Real-ESRGAN ONNX (dan kandidat TFLite) di ponsel Android fisik; ukur waktu, memori, dan ukuran APK.
2. Mesin ONNX dengan tile, progres, dan pembatalan di isolate.
3. Layar utama, panel pengaturan, dan slider sebelum/sesudah.
4. Simpan dan bagikan PNG/JPG/WebP.
5. Preset Foto, Dokumen, Ilustrasi dan pra/pasca-proses.
6. Mesin Cepat dan cadangan klasik.
7. Analisis gambar lokal dan OCR.
8. Batch, riwayat lokal, notifikasi progres, dan restorasi wajah.
9. Rilis APK gratis.

Jangan mencoba menyelesaikan semua area sekaligus jika pengguna hanya meminta satu fitur. Utamakan satu perubahan yang selesai, teruji, dan terintegrasi daripada banyak perubahan setengah jadi.

## 12. Testing Rules

- Tambahkan atau perbarui tes untuk fungsionalitas baru (`flutter_test`, `integration_test`).
- Pastikan tes deterministik; gunakan gambar fixture kecil di repository, bukan gambar dari internet.
- Uji jalur sukses, validasi input (format salah, file rusak, gambar terlalu besar), pembatalan, dan fallback antar mesin.
- Uji fungsi murni (hitung tile, gabung tile, format ukuran, hitung dimensi hasil) dengan unit test.
- Uji widget penting (CompareSlider, panel progres) dengan widget test bila memungkinkan.
- Inferensi model sungguhan hanya bisa diuji di perangkat/emulator; jangan menganggap unit test mewakili performa ponsel.
- Jangan menyatakan test lulus jika belum benar-benar dijalankan.
- Jangan mengabaikan kegagalan test yang berkaitan dengan perubahan.

Untuk perubahan alur penting, uji rangkaian: pilih gambar, proses, bandingkan, simpan, lalu cek dimensi dan format file hasil.

## 13. Secret dan Git Safety

- Jangan commit `.env`, keystore (`*.jks`, `*.keystore`), `key.properties`, file kredensial, atau token.
- Periksa `.gitignore` sebelum staging.
- MVP tidak memerlukan secret. Jika suatu fitur nanti memerlukannya, jangan taruh di kode aplikasi karena APK bisa dibongkar.
- Simpan keystore penandatanganan di luar repository dan cadangkan dengan aman; kehilangannya berarti tidak bisa memperbarui aplikasi di Play Store.
- Jangan commit, push, force push, atau mengubah repository remote tanpa izin pengguna.

Jika secret sudah terlanjur terpublikasi, beri tahu pengguna untuk mencabut atau merotasinya.

## 14. Boundaries

### Allowed Without Asking

- Membaca file dan memeriksa struktur direktori.
- Menjalankan `flutter run`, `flutter analyze`, dan `flutter test`.
- Mengedit file yang relevan dengan tugas.
- Memeriksa aplikasi di emulator/perangkat yang sudah terhubung.
- Memperbaiki bug yang muncul akibat perubahan yang sedang dikerjakan.

### Ask First

- Menginstal, menghapus, atau meng-upgrade dependency (termasuk model baru dan upgrade Flutter SDK).
- Mengubah `minSdk`, `targetSdk`, Application ID, atau konfigurasi Gradle penting.
- Menambahkan izin Android baru di `AndroidManifest.xml`.
- Menghapus file penting atau aset pengguna.
- Menambahkan backend, database server, atau layanan eksternal.
- Mengirim gambar pengguna ke layanan mana pun.
- Mengubah konfigurasi rilis atau penandatanganan.
- Commit, push, force push, atau membuka pull request.
- Perubahan arsitektur besar di luar ruang lingkup tugas.
- Memakai model atau pustaka yang lisensinya belum diperiksa.

### Never

- Commit secret, keystore, file `.env`, atau dokumen pribadi.
- Mengunggah gambar pengguna ke server tanpa persetujuan eksplisit.
- Memalsukan hasil atau progres.
- Memproses gambar besar tanpa tile hingga membuat aplikasi kehabisan memori.
- Menjalankan inferensi berat di isolate utama.
- Memodifikasi direktori generated output atau dependencies secara manual (`build/`, `.dart_tool/`, file `*.g.dart` hasil generator).
- Mengaku telah menguji di perangkat, kualitas hasil, build, atau tes jika tidak dilakukan.
- Menyatakan teks pada hasil restorasi dokumen pasti akurat.
- Menjalankan build rilis berulang sebagai pengganti hot reload.
- Menandai tugas selesai jika acceptance criteria belum terpenuhi.

## 15. Definition of Done

Sebuah tugas dianggap selesai jika:

- Kebutuhan pengguna telah diterapkan tanpa perubahan tidak relevan.
- Aplikasi telah diperiksa di emulator/perangkat jika tersedia.
- Masalah yang ditemukan selama inspeksi telah diperbaiki dan diperiksa ulang.
- Hasil telah dibandingkan secara visual dengan gambar asli jika tugas berkaitan dengan kualitas.
- Tidak ada kebocoran memori, ANR, atau crash pada gambar uji yang relevan.
- `flutter analyze` dan tes yang tersedia telah dijalankan sesuai kebutuhan.
- Tidak ada secret atau data pribadi yang ikut masuk ke perubahan.
- Keterbatasan verifikasi dilaporkan dengan jujur.

## 16. Final Report

Setelah menyelesaikan tugas, berikan ringkasan:

1. **Perubahan:** file dan fitur yang diperbarui.
2. **Live preview:** layar dan perangkat/emulator yang benar-benar diperiksa.
3. **Perbaikan iteratif:** masalah yang ditemukan dan cara memperbaikinya.
4. **Validasi:** analyze, tes, atau build yang benar-benar dijalankan, plus gambar uji yang dipakai.
5. **Status integrasi:** memakai model nyata atau masih membutuhkan integrasi.
6. **Catatan:** masalah tersisa dan hal yang membutuhkan tindakan pengguna.

Jangan mengklaim semua fitur berjalan hanya berdasarkan tampilan visual.

**Final principle: Implement carefully, inspect the real application, fix what is wrong, verify the result, and report honestly.**

## 17. Catatan implementasi dan keputusan

Dokumen acuan: `README.md`, `ROADMAP.md`, dan `UI.md`. Perbarui dokumen yang relevan setiap kali ada perubahan fitur atau tampilan.

Bagian ini diisi seiring project berjalan. Catat keputusan penting agar tidak perlu ditebak ulang.

- Arsitektur: sepenuhnya di perangkat Android, tanpa backend, database server, dan login.
- Platform: Android saja; versi ini adalah port dari proyek web Jernih (Vite + React).
- Nama aplikasi: `Jernih`; nama repository: `Jernih-app`. Application ID `com.zilong.jernih` dan minSdk sementara API 26.
- Kandidat mesin kualitas: Real-ESRGAN general x4v3 ONNX (4,871,181 byte, SHA-256 `09b757accd747d7e423c1d352b3e8f23e77cc5742d04bae958d4eb8082b76fa4`, sumber Hugging Face `Heliosoph/realesrgan-onnx` commit `488e5dda07333179f229a6205d92135eea4c25e9`, lisensi BSD-3-Clause menurut model card; konversi pihak ketiga). File sudah ter-bundle dan hash cocok; belum diuji di Android.
- Kandidat mesin cepat: model ESRGAN ringan TFLite; belum dipilih. Model TFJS dari UpscalerJS tidak bisa dipakai langsung di Flutter.
- Kandidat paket ONNX Runtime untuk Flutter: `flutter_onnxruntime 1.9.1`; paket diverifikasi dari pub.dev dan belum diuji di Android fisik/background isolate.
- Saran AI berbasis puter.js tidak dipakai; digantikan analisis gambar lokal.
- Login Google/Firebase dari versi web tidak dibawa; pembatasan 4× diganti dengan pemeriksaan kemampuan/memori perangkat bila perlu.
- Ukuran tile final dan batas megapiksel menunggu pengukuran memori dan uji seam di emulator/ponsel fisik (titik awal dari versi web: tile 128 px + padding 12 px, batas hasil 32 MP). Fixture Fase 0 tersedia di `test/fixtures`.
- Cara distribusi belum ditentukan.
