#!/usr/bin/env bash
set -e
if [ -z "$1" ]; then
  echo 'usage: bash tool/ship.sh "commit message"'
  exit 1
fi
flutter analyze
mkdir -p docs
{
  echo '# pubspec.yaml'; cat pubspec.yaml
  echo; echo '# build-apk.yml'; cat .github/workflows/build-apk.yml
  echo; echo '# android/app/build.gradle.kts'; cat android/app/build.gradle.kts
  echo; echo '# AndroidManifest.xml'; cat android/app/src/main/AndroidManifest.xml
  for f in $(find lib -name '*.dart' | sort); do
    echo; echo "# ===== $f ====="; cat "$f"
  done
} > docs/CODE_SNAPSHOT.txt
git add .
git commit -m "$1"
git push
