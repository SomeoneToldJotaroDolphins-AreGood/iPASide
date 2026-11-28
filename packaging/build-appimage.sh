#!/usr/bin/env bash
set -euo pipefail

# Build the Flutter Linux release binary + portable Python engine and package
# them into an x86_64 AppImage (`dist/iPASide-<version>-x86_64.AppImage`).

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION=""
SKIP_ENGINE=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --version)
      VERSION="$2"
      shift 2
      ;;
    --skip-engine)
      SKIP_ENGINE=1
      shift
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
done

if [[ -z "$VERSION" ]]; then
  VERSION="$(sed -nE 's/^version:\s*([^+[:space:]]+).*/\1/p' "$ROOT/src/iPASide.Flutter/pubspec.yaml" | head -n1)"
fi
if [[ -z "$VERSION" ]]; then
  echo "error: unable to resolve version from pubspec.yaml" >&2
  exit 1
fi

DIST="$ROOT/dist"
ENGINE_DIR="$DIST/engine"
APPDIR="$DIST/AppDir"
FLUTTER_DIR="$ROOT/src/iPASide.Flutter"
BUNDLE_DIR="$FLUTTER_DIR/build/linux/x64/release/bundle"
OUT_APPIMAGE="$DIST/iPASide-${VERSION}-x86_64.AppImage"

if [[ "$SKIP_ENGINE" -eq 0 || ! -x "$ENGINE_DIR/python/bin/python3" ]]; then
  bash "$ROOT/packaging/build-engine.sh" --out "$ENGINE_DIR"
fi

echo "== Building Flutter Linux release ($VERSION) =="
pushd "$FLUTTER_DIR" >/dev/null
flutter build linux --release
popd >/dev/null

if [[ ! -x "$BUNDLE_DIR/ipaside" ]]; then
  echo "error: expected Flutter Linux bundle at $BUNDLE_DIR/ipaside" >&2
  exit 1
fi

echo "== Assembling AppDir =="
rm -rf "$APPDIR"
mkdir -p "$APPDIR/usr/bin"
cp -a "$BUNDLE_DIR/"* "$APPDIR/usr/bin/"
cp -a "$ENGINE_DIR" "$APPDIR/usr/bin/engine"

if command -v patchelf >/dev/null 2>&1; then
  echo "== Normalizing ELF RPATHs =="
  patchelf --set-rpath '$ORIGIN/lib' "$APPDIR/usr/bin/ipaside"
  for so in "$APPDIR/usr/bin/lib/"*.so*; do
    [[ -f "$so" && ! -L "$so" ]] || continue
    patchelf --set-rpath '$ORIGIN' "$so" 2>/dev/null || true
  done
fi

# Sanity check dynamic library linkage for missing host libs or leaked cache RPATHs
LDD_OUT="$(ldd "$APPDIR/usr/bin/ipaside")"
if echo "$LDD_OUT" | grep -q 'not found'; then
  echo "error: unresolved shared library dependencies in ipaside:" >&2
  echo "$LDD_OUT" | grep 'not found' >&2
  exit 1
fi
if echo "$LDD_OUT" | grep -q '\.cache/ipaside-build-tools'; then
  echo "error: leaked build-toolchain RPATH detected:" >&2
  echo "$LDD_OUT" | grep '\.cache/ipaside-build-tools' >&2
  exit 1
fi

cat <<'EOF' > "$APPDIR/AppRun"
#!/usr/bin/env bash
set -euo pipefail
HERE="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
export LD_LIBRARY_PATH="$HERE/usr/bin/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
exec "$HERE/usr/bin/ipaside" "$@"
EOF
chmod +x "$APPDIR/AppRun"

cat <<'EOF' > "$APPDIR/io.github.ipaside.iPASide.desktop"
[Desktop Entry]
Type=Application
Name=iPASide
Comment=Sign and sideload iOS apps on Linux without jailbreak
Exec=ipaside
Icon=ipaside
Categories=Utility;Development;
Terminal=false
StartupWMClass=io.github.ipaside.iPASide
EOF

if command -v desktop-file-validate >/dev/null 2>&1; then
  desktop-file-validate "$APPDIR/io.github.ipaside.iPASide.desktop"
fi

cp -f "$ROOT/docs/brand/icon.png" "$APPDIR/ipaside.png"
cp -f "$ROOT/docs/brand/icon.png" "$APPDIR/.DirIcon"

# Smoke test the staged engine inside AppDir before packing AppImage
"$APPDIR/usr/bin/engine/python/bin/python3" -E -u -X utf8 -m ipaside_engine doctor --json >/dev/null

APPIMAGETOOL_BIN="${APPIMAGETOOL:-}"
if [[ -z "$APPIMAGETOOL_BIN" ]]; then
  if command -v appimagetool >/dev/null 2>&1; then
    APPIMAGETOOL_BIN="$(command -v appimagetool)"
  elif command -v appimagetool-x86_64.AppImage >/dev/null 2>&1; then
    APPIMAGETOOL_BIN="$(command -v appimagetool-x86_64.AppImage)"
  elif [[ -x "/home/baris/.cache/ipaside-build-tools/appimagetool-x86_64.AppImage" ]]; then
    APPIMAGETOOL_BIN="/home/baris/.cache/ipaside-build-tools/appimagetool-x86_64.AppImage"
  fi
fi

if [[ -z "$APPIMAGETOOL_BIN" || ! -x "$APPIMAGETOOL_BIN" ]]; then
  echo "error: appimagetool not found (set APPIMAGETOOL or install appimagetool on PATH)" >&2
  exit 1
fi

echo "== Packing AppImage ($OUT_APPIMAGE) =="
rm -f "$OUT_APPIMAGE"
ARCH=x86_64 "$APPIMAGETOOL_BIN" --appimage-extract-and-run "$APPDIR" "$OUT_APPIMAGE"
chmod +x "$OUT_APPIMAGE"

(
  cd "$DIST"
  sha256sum "$(basename "$OUT_APPIMAGE")" > SHA256SUMS.txt
)

echo "== Built $OUT_APPIMAGE ($(du -sh "$OUT_APPIMAGE" | cut -f1)) =="
cat "$DIST/SHA256SUMS.txt"
