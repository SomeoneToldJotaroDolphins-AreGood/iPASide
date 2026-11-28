#!/usr/bin/env bash
set -euo pipefail

# Build a self-contained portable Python 3.12 runtime + iPASide.Engine bundle
# suitable for embedding next to the Flutter Linux runner (`engine/python/bin/python3`).

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT_DIR="${1:-$ROOT/dist/engine}"
PY_BIN=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --out)
      OUT_DIR="$2"
      shift 2
      ;;
    --python-base)
      PY_BIN="$2"
      shift 2
      ;;
    *)
      OUT_DIR="$1"
      shift
      ;;
  esac
done

if [[ -z "$PY_BIN" ]]; then
  if [[ -n "${IPASIDE_PYTHON_BASE:-}" && -x "${IPASIDE_PYTHON_BASE}/bin/python3" ]]; then
    PY_BIN="${IPASIDE_PYTHON_BASE}/bin/python3"
  elif command -v uv >/dev/null 2>&1; then
    PY_BIN="$(uv python find 3.12 2>/dev/null || true)"
  fi
fi

if [[ -z "$PY_BIN" || ! -x "$PY_BIN" ]]; then
  echo "error: could not locate a standalone Python 3.12 interpreter (install via 'uv python install 3.12' or pass --python-base)" >&2
  exit 1
fi

PY_REAL="$(readlink -f "$PY_BIN")"
PY_BASE="$(cd "$(dirname "$PY_REAL")/.." && pwd)"
PY_VER="$("$PY_REAL" -c 'import sys; print(f"{sys.version_info.major}.{sys.version_info.minor}")')"
ENG="$OUT_DIR/python"
SITE="$ENG/lib/python$PY_VER/site-packages"

echo "== Preparing standalone engine bundle in $ENG (from $PY_BASE) =="
rm -rf "$OUT_DIR"
mkdir -p "$ENG/bin" "$SITE"

# Copy interpreter binary and create relative symlinks python / python3 -> python3.12
cp -a "$PY_REAL" "$ENG/bin/python$PY_VER"
ln -sf "python$PY_VER" "$ENG/bin/python3"
ln -sf "python$PY_VER" "$ENG/bin/python"

# Copy libpython shared libraries if present alongside the base interpreter
if [[ -d "$PY_BASE/lib" ]]; then
  mkdir -p "$ENG/lib"
  while IFS= read -r -d '' libfile; do
    cp -a "$libfile" "$ENG/lib/"
  done < <(find "$PY_BASE/lib" -maxdepth 1 \( -name 'libpython*.so*' -o -name 'lib*.so*' \) -print0 2>/dev/null || true)
fi

# Copy stdlib (excluding tests, Tk, ensurepip, config, site-packages, __pycache__)
SRC_STDLIB="$PY_BASE/lib/python$PY_VER"
DST_STDLIB="$ENG/lib/python$PY_VER"
mkdir -p "$DST_STDLIB"

rsync_or_tar_copy() {
  if command -v rsync >/dev/null 2>&1; then
    rsync -a \
      --exclude='site-packages' \
      --exclude='__pycache__' \
      --exclude='*.pyc' \
      --exclude='tkinter' \
      --exclude='idlelib' \
      --exclude='turtledemo' \
      --exclude='test' \
      --exclude='tests' \
      --exclude='ensurepip' \
      --exclude='pydoc_data' \
      --exclude='config-*' \
      "$SRC_STDLIB/" "$DST_STDLIB/"
  else
    tar -C "$SRC_STDLIB" \
      --exclude='./site-packages' \
      --exclude='__pycache__' \
      --exclude='*.pyc' \
      --exclude='./tkinter' \
      --exclude='./idlelib' \
      --exclude='./turtledemo' \
      --exclude='./test' \
      --exclude='./tests' \
      --exclude='./ensurepip' \
      --exclude='./pydoc_data' \
      --exclude='./config-*' \
      -cf - . | tar -C "$DST_STDLIB" -xf -
  fi
}

echo "== Copying Python $PY_VER standard library =="
rsync_or_tar_copy
mkdir -p "$SITE"

echo "== Installing engine runtime dependencies =="
if "$PY_REAL" -m pip --version >/dev/null 2>&1; then
  "$PY_REAL" -m pip install \
    --disable-pip-version-check \
    --no-warn-script-location \
    --ignore-installed \
    --target "$SITE" \
    -r "$ROOT/src/iPASide.Engine/requirements.txt"
elif command -v uv >/dev/null 2>&1; then
  uv pip install \
    --python "$PY_REAL" \
    --target "$SITE" \
    -r "$ROOT/src/iPASide.Engine/requirements.txt"
else
  echo "error: neither pip on $PY_REAL nor uv found to install requirements" >&2
  exit 1
fi

echo "== Copying ipaside_engine package =="
cp -a "$ROOT/src/iPASide.Engine/ipaside_engine" "$SITE/ipaside_engine"
find "$SITE/ipaside_engine" -type d -name '__pycache__' -exec rm -rf {} + 2>/dev/null || true

echo "== Pruning unused heavy dependencies =="
PRUNE_DIRS=(
  "av"
  "av.libs"
  "bin"
  "jedi"
  "parso"
  "setuptools"
  "pip"
  "wheel"
  "images"
  "unicorn/include"
  "unicorn/lib"
)
for rel in "${PRUNE_DIRS[@]}"; do
  target="$SITE/$rel"
  if [[ "$rel" == "unicorn/lib" && -d "$target" ]]; then
    # Keep libunicorn.so*; remove static .a archive (~45+ MB)
    find "$target" -name '*.a' -delete 2>/dev/null || true
    continue
  fi
  if [[ -e "$target" ]]; then
    rm -rf "$target"
  fi
done
find "$SITE" -type f -name '*.a' -delete 2>/dev/null || true

echo "== Precompiling Python bytecode =="
"$ENG/bin/python3" -E -m compileall -q -j 0 "$DST_STDLIB" >/dev/null 2>&1 || true

echo "== Smoke testing bundled engine imports =="
"$ENG/bin/python3" -E -u -X utf8 -c "
import ipaside_engine.__main__
import ipaside_engine.anisette_worker
import ipaside_engine.anisette_remote
import wsproto
import pymobiledevice3.utils
import pymobiledevice3.usbmux
import pymobiledevice3.lockdown
import pymobiledevice3.services.installation_proxy
import pymobiledevice3.services.afc
import pymobiledevice3.irecv
import anisette
import unicorn
import PIL.Image
import cryptography.hazmat.primitives.serialization.pkcs12
print('import smoke ok')
"
"$ENG/bin/python3" -E -u -X utf8 -m ipaside_engine version --json

echo "== Engine bundle complete ($(du -sh "$ENG" | cut -f1)) =="
