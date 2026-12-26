#!/bin/sh
set -eu
HERE=$(cd "$(dirname "$0")" && pwd)
IMG="$HERE/boot.img"
RELEASE_URL="https://github.com/sudo-apt-update-user/HakiOS-lemonade/releases/download/v0.1-kernel-boot/boot.img"
EXPECTED_SHA="69457161f272faa0c296c37c29f9e622ecabaf6de5cc546a1e407895c711d31d"

if [ ! -f "$IMG" ]; then
  echo "boot.img not found next to boot-ram.sh; downloading from GitHub Release..."
  curl -fL "$RELEASE_URL" -o "$IMG"
fi

if command -v sha256sum >/dev/null 2>&1; then
  ACTUAL_SHA=$(sha256sum "$IMG" | awk '{print $1}')
  if [ "$ACTUAL_SHA" != "$EXPECTED_SHA" ]; then
    echo "error: boot.img SHA-256 mismatch ($ACTUAL_SHA != $EXPECTED_SHA)" >&2
    exit 1
  fi
fi

echo "Booting $IMG in RAM (nothing is flashed to storage)..."
exec fastboot boot "$IMG"
