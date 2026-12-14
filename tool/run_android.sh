#!/usr/bin/env bash
# Compila con JDK 17 sin cambiar el Java global de la máquina.
set -euo pipefail
cd "$(dirname "$0")/.."
export JAVA_HOME="${FORMA_JDK:-/usr/lib/jvm/java-17-openjdk-amd64}"
export PATH="$JAVA_HOME/bin:$PATH"
test -f assets/exercises/index.json || python3 tool/catalog.py
flutter pub get
(cd android && ./gradlew assembleDebug --max-workers=4)
adb install -r build/app/outputs/flutter-apk/app-debug.apk
adb shell am start -W -n mx.entrena.forma/.MainActivity
