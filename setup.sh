#!/usr/bin/env bash
# Jalankan SEKALI di folder proyek ini: bash setup.sh
set -e
flutter create --org id.pribadi --project-name dompetku --platforms android .
rm -f test/widget_test.dart

MANIFEST=android/app/src/main/AndroidManifest.xml
# Izin INTERNET wajib ada agar build RELEASE bisa mengakses Google Apps Script
if ! grep -q "android.permission.INTERNET" "$MANIFEST"; then
  sed -i 's#<manifest xmlns:android="http://schemas.android.com/apk/res/android">#&\n    <uses-permission android:name="android.permission.INTERNET"/>#' "$MANIFEST"
fi
sed -i 's#android:label="[^"]*"#android:label="Dompetku"#' "$MANIFEST"

flutter pub get
echo "Selesai. Jalankan: flutter run   atau   flutter build apk --release"
