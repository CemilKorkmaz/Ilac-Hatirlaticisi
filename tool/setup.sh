#!/usr/bin/env bash
# One-time setup: creates the Android/iOS folders, patches them for local
# notifications and fetches the packages.
#
#   bash tool/setup.sh
#
set -euo pipefail

cd "$(dirname "$0")/.."

if ! command -v flutter >/dev/null 2>&1; then
  echo "❌ Flutter bulunamadı. https://docs.flutter.dev/get-started/install adresinden kur."
  exit 1
fi

echo "ℹ️  Flutter: $(flutter --version | head -n 1)"

if [ ! -d android ] || [ ! -d ios ]; then
  echo "ℹ️  android/ ve ios/ oluşturuluyor (flutter create)…"
  backup="$(mktemp -d)"
  cp -R lib "$backup/lib"
  cp -R test "$backup/test"
  cp pubspec.yaml "$backup/pubspec.yaml"
  cp analysis_options.yaml "$backup/analysis_options.yaml"
  cp .gitignore "$backup/gitignore"

  # Generated files only — our own sources are restored right after.
  flutter create . \
    --project-name ilac_hatirlaticisi \
    --org com.ceko.ilac \
    --platforms=android,ios \
    --description "İlaç ve Vitamin Hatırlatıcısı"

  rm -rf lib test
  cp -R "$backup/lib" lib
  cp -R "$backup/test" test
  cp "$backup/pubspec.yaml" pubspec.yaml
  cp "$backup/analysis_options.yaml" analysis_options.yaml
  cp "$backup/gitignore" .gitignore
  rm -rf "$backup"
fi

echo "ℹ️  Android bildirim ayarları uygulanıyor…"
python3 tool/apply_platform_config.py

echo "ℹ️  Paketler indiriliyor…"
flutter pub get

if [ -f assets/icon/app_icon.png ]; then
  echo "ℹ️  Uygulama simgesi üretiliyor…"
  dart run flutter_launcher_icons
fi

cat <<'DONE'

✅ Hazır!

  flutter devices          # cihazları listele
  flutter run              # uygulamayı çalıştır
  flutter test             # testleri çalıştır

iOS için:  cd ios && pod install   (CocoaPods kuruluysa)
DONE
