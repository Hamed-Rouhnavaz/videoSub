#!/usr/bin/env bash
set -e
if [ -z "$1" ]; then
  echo 'usage: bash tool/set_app_name.sh "App name"'
  exit 1
fi
sed -i "s|android:label=\"[^\"]*\"|android:label=\"$1\"|" android/app/src/main/AndroidManifest.xml
grep -n 'android:label' android/app/src/main/AndroidManifest.xml
