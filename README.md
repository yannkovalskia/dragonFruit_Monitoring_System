# dragonfruit_monitoring

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Firebase Setup

File konfigurasi Firebase (`lib/firebase_options.dart`, `android/app/google-services.json`, dan `firebase.json`) dikecualikan dari repository ini untuk menjaga keamanan kredensial.

Untuk menjalankan project secara lokal:
1. Jalankan `flutterfire configure`, **atau**
2. Salin file template berikut dan isi dengan konfigurasi Firebase project Anda:
   - `lib/firebase_options.dart.example` -> `lib/firebase_options.dart`
   - `android/app/google-services.json.example` -> `android/app/google-services.json`
   - `firebase.json.example` -> `firebase.json`
