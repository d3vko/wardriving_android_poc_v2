#!/usr/bin/env bash
# Build Flutter release APK + marketing rename + ZIP into dist/ (gitignored).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

VERSION_NAME="$(python3 - <<'PY'
from pathlib import Path
import re
text = Path('pubspec.yaml').read_text()
m = re.search(r'^version:\s*([0-9.]+)\+([0-9]+)', text, re.M)
print(m.group(1) if m else '0.0.0')
PY
)"
APK_SRC="$ROOT/build/app/outputs/flutter-apk/app-release.apk"
DIST="$ROOT/dist"
mkdir -p "$DIST"

flutter pub get
if grep -q 'drift_dev\|build_runner' pubspec.yaml; then
  dart run build_runner build --delete-conflicting-outputs || true
fi
flutter build apk --release

MARKETING="Wardriving-RFVillageMX-${VERSION_NAME}.apk"
cp -f "$APK_SRC" "$DIST/$MARKETING"
ZIP_NAME="wardriving_v${VERSION_NAME}.zip"
rm -f "$DIST/$ZIP_NAME"
(
  cd "$DIST"
  zip -9 -j "$ZIP_NAME" "$MARKETING"
)
ls -lh "$DIST/$MARKETING" "$DIST/$ZIP_NAME"
echo "OK: $DIST/$MARKETING"
