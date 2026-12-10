# Jernih — AI Image Restorer & Upscaler (Flutter / Android)

Aplikasi Android untuk memperjelas gambar yang blur, beresolusi kecil, atau rusak oleh kompresi JPEG, termasuk foto, ilustrasi, dan dokumen bertulisan seperti piagam atau sertifikat. Seluruh proses berjalan **di perangkat pengguna** (on-device), jadi gambar tidak diunggah ke server mana pun dan proyek ini bisa dibuat serta dibagikan **sepenuhnya gratis**.

> Status: proyek Flutter baru dimulai (Fase 0). Dokumen ini adalah versi Flutter dari proyek web Jernih sebelumnya (Vite + React). Hasil uji dari versi web hanya dipakai sebagai acuan, bukan bukti bahwa mesin sudah jalan di Android.

## Pendekatan

Blur sedang sampai berat dan artefak kompresi tidak bisa diselesaikan hanya dengan sharpen. Karena itu aplikasi memakai model **restorasi + super-resolution** yang dilatih menangani gambar rusak (blur, noise, kompresi):

| Peran | Teknologi |
| --- | --- |
| Mesin utama (kualitas) | Real-ESRGAN (varian general x4v3) berformat ONNX lewat ONNX Runtime untuk Flutter (CPU/XNNPACK, NNAPI bila stabil) |
| Mode Cepat | Model ESRGAN ringan berformat TFLite lewat `tflite_flutter` (kandidat; diputuskan saat spike) |
| Cadangan tanpa AI | Lanczos + unsharp mask memakai paket `image` (Dart) |
| OCR lokal | Google ML Kit Text Recognition (`google_mlkit_text_recognition`), berjalan offline |
| Opsional lanjutan | Restorasi wajah (GFPGAN/CodeFormer, cek lisensi) |

## Fitur

**Fitur inti (MVP)**
- Pilih gambar dari galeri (Photo Picker), kamera, atau terima gambar lewat menu Bagikan dari aplikasi lain
- Preset: **Foto**, **Dokumen/Teks**, **Ilustrasi/Anime**
- Skala 2x dan 4x dengan mode Cepat atau Kualitas
- Pemrosesan per tile dengan padding agar gambar besar tidak membuat aplikasi kehabisan memori
- Progres per tile, estimasi waktu, dan tombol batal
- Slider sebelum/sesudah dengan zoom dan geser
- Simpan ke galeri (PNG, JPG, atau WebP) dan bagikan lewat menu Bagikan Android
- Peringatan jujur: AI menebak detail, terutama pada teks kecil

**Peningkatan kualitas**
- Pra-proses opsional: kurangi artefak kompresi/noise sebelum upscale
- Pasca-proses opsional: sharpen dan kontras dengan slider
- Mode Dokumen: nilai awal khusus untuk teks dan garis, dengan peringatan bahwa karakter kecil bisa salah ditebak
- OCR lokal: bandingkan teks sebelum/sesudah dan sorot kata yang berbeda

**Analisis gambar (lokal, tanpa layanan eksternal)**
- Perkiraan tingkat blur (misalnya variansi Laplacian) dan saran preset serta skala
- Ditandai sebagai saran; fitur inti tidak bergantung padanya
- Versi web memakai puter.js; SDK itu berbasis JavaScript dan tidak dipakai di Flutter. Jika kelak ingin saran AI berbasis cloud, perlu keputusan terpisah dan persetujuan eksplisit pengguna.

**Fitur lanjutan (opsional)**
- Antrean batch dan ekspor ZIP
- Riwayat lokal (database lokal) dengan tombol hapus semua
- Notifikasi progres saat aplikasi di latar belakang
- Restorasi wajah

## Alur penggunaan

1. Pilih gambar dari galeri atau bagikan gambar ke Jernih.
2. Pilih preset dan skala (atau pakai saran otomatis).
3. Ketuk "Perjelas gambar" dan tunggu progres.
4. Bandingkan hasil dengan slider, terutama bagian teks atau wajah.
5. Simpan ke galeri atau bagikan.

## Tech Stack (semua gratis)

| Bagian | Teknologi |
| --- | --- |
| Framework | Flutter + Dart (target Android) |
| UI | Material 3 |
| State management | Riverpod |
| Mesin kualitas | ONNX Runtime (paket Flutter) + model Real-ESRGAN ONNX |
| Mesin cepat | `tflite_flutter` + model ESRGAN ringan (TFLite) |
| Pemrosesan | `Isolate` Dart (`Isolate.run` / isolate berumur panjang) |
| Pengolahan gambar | Paket `image` |
| OCR | `google_mlkit_text_recognition` |
| Pilih/simpan/bagikan | `image_picker`, `gal`, `share_plus`, `receive_sharing_intent` (opsional) |
| Penyimpanan | Tidak ada server; opsional database lokal (Drift/Isar) |
| Distribusi | APK/AAB lewat GitHub Releases (gratis); Google Play butuh biaya pendaftaran satu kali |

Tidak ada backend, database server, maupun login pada MVP. Itu yang membuat biaya tetap nol. Nama paket di atas adalah kandidat; versi dan kompatibilitasnya diperiksa di pub.dev sebelum dipasang.

## Arsitektur

```
Perangkat Android
  ├─ UI Flutter (Riverpod) -> Isolate pemrosesan
  │     ├─ pra-proses (artefak kompresi/noise)
  │     ├─ tile + padding -> model (ONNX Real-ESRGAN | ESRGAN ringan TFLite)
  │     ├─ gabung tile -> pasca-proses (sharpen/kontras)
  │     └─ cadangan: Lanczos + unsharp mask
  ├─ Slider sebelum/sesudah, simpan ke galeri, bagikan
  └─ OCR lokal (ML Kit) atas permintaan pengguna

Distribusi
  └─ APK/AAB + file model di assets (tanpa unduhan model saat pertama dipakai)
```

- Gambar tidak pernah meninggalkan perangkat.
- Jika akselerasi perangkat (NNAPI/GPU delegate) tidak stabil, mesin kualitas jatuh ke CPU (lebih lambat) atau pengguna diarahkan ke mode Cepat.

## Struktur Folder (rencana)

```
jernih_app/
├── android/
├── assets/
│   └── models/              # realesr-general-x4v3.onnx, model TFLite
├── lib/
│   ├── main.dart
│   ├── app.dart
│   ├── core/                # tema, konstanta, util format
│   ├── features/
│   │   ├── workspace/       # halaman utama, pengaturan, hasil
│   │   ├── compare/         # CompareSlider
│   │   ├── ocr/
│   │   └── about/
│   ├── engines/             # upscale_engine.dart, onnx_engine.dart, tflite_engine.dart, classic_engine.dart
│   ├── processing/          # tile, gabung tile, pra/pasca-proses, isolate runner
│   └── providers/           # Riverpod
├── test/
│   └── fixtures/            # gambar uji sintetis, tanpa data pribadi
├── integration_test/
├── pubspec.yaml
├── analysis_options.yaml
└── README.md
```

## Menjalankan Secara Lokal

Prasyarat: Flutter SDK stabil terbaru, Android Studio atau Android SDK, serta emulator atau ponsel Android dengan USB debugging. Uji kecepatan dan memori sebaiknya di **ponsel fisik**, bukan emulator.

```bash
flutter pub get
flutter run
```

Tidak ada file `.env` yang wajib untuk MVP. Untuk rilis, gunakan `flutter build apk --split-per-abi` (atau `flutter build appbundle`).

## Distribusi gratis

1. Dorong kode ke repository GitHub.
2. Build APK per-ABI dan unggah ke GitHub Releases.
3. Pastikan ukuran APK wajar: model ikut ter-bundle dan pustaka native ONNX Runtime menambah ukuran per ABI.

## Batasan yang perlu diketahui

- AI **menebak** detail yang masuk akal, bukan memulihkan detail asli. Teks kecil, nomor, tanda tangan, dan wajah bisa terlihat tajam tetapi salah.
- Hasil restorasi dokumen resmi hanya untuk keterbacaan dan tampilan. Jangan dipakai sebagai pengganti dokumen asli, dan cek ulang teks penting dengan sumbernya.
- Pemrosesan di ponsel lebih lambat daripada GPU server, terutama untuk gambar besar dan ponsel kelas bawah.
- Batas ukuran input aman ditentukan oleh memori perangkat dan akan ditetapkan lewat uji di ponsel fisik.
- Android dapat menghentikan proses di latar belakang; proses panjang perlu penanganan khusus.
- Periksa lisensi setiap model (misalnya model wajah punya batasan penggunaan komersial) dan ukuran file sebelum dipakai.
- Jangan menaruh dokumen pribadi pengguna di repository sebagai fixture.

## Dokumentasi

- [`ROADMAP.md`](ROADMAP.md): checklist progres dan prioritas pengerjaan.
- [`UI.md`](UI.md): panduan tampilan dan alur pengguna.
- [`AGENTS.md`](AGENTS.md): aturan kerja untuk agent AI.

## Roadmap ringkas

- [ ] Spike: Real-ESRGAN ONNX dan model TFLite di ponsel Android fisik
- [ ] Mesin ONNX dengan tile, progres, dan batal di isolate
- [ ] Slider sebelum/sesudah, simpan, dan bagikan
- [ ] Preset, pra/pasca-proses, dan cadangan klasik
- [ ] Mode Cepat (TFLite)
- [ ] Analisis gambar lokal dan OCR
- [ ] Rilis APK gratis

Rincian lengkap ada di `ROADMAP.md`.

## Lisensi

Belum ditentukan. Perhatikan lisensi model dan pustaka pihak ketiga.
