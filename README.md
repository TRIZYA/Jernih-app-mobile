# Jernih

Jernih adalah aplikasi Flutter untuk meningkatkan kejernihan dan resolusi gambar secara langsung di perangkat Android. Pemrosesan dilakukan secara on-device menggunakan engine klasik, TensorFlow Lite, dan ONNX Runtime.

## Deskripsi Project

- Nama aplikasi: **Jernih**
- Package Android: `com.zilong.jernih`
- Platform utama: Android
- Model AI: `assets/models/`

## Persyaratan

- Flutter dan Dart SDK yang kompatibel dengan `pubspec.yaml`
- Android Studio atau Android SDK
- Android SDK minimum API 26 (Android 8.0)
- Perangkat Android atau emulator

## Instalasi Development

```bash
git clone <URL_REPOSITORY>
cd image-scaler-app
flutter doctor
flutter pub get
flutter devices
flutter run
```

## Membuat APK Release

```bash
flutter build apk --release
```

APK tersedia di `build/app/outputs/flutter-apk/app-release.apk`.

Salinan APK yang siap dibagikan berada di `app/app-release.apk`.

Untuk APK terpisah berdasarkan arsitektur perangkat:

```bash
flutter build apk --release --split-per-abi
```

## Instalasi APK Ke Android

Dengan perangkat yang terhubung melalui USB debugging:

```bash
flutter install --release
```

Atau salin `app/app-release.apk` ke Android, buka file tersebut, lalu pilih **Install**. Aktifkan izin instalasi dari sumber tidak dikenal jika diminta.

## Test

```bash
flutter test
```

## Struktur Folder

```text
lib/           Kode sumber Flutter
assets/models/ Model pemrosesan gambar
android/       Konfigurasi Android
test/          Unit test dan widget test
app/           APK release
```

Pemrosesan gambar dan model AI dapat menggunakan memori cukup besar, sedangkan ukuran APK release besar karena model disertakan di dalam aplikasi.
