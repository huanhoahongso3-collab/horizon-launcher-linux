#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 4 ]]; then
  echo "Usage: $0 BINARY VERSION ASSETS_DIR OUT_DIR" >&2
  exit 1
fi

BINARY="$1"
VERSION="$2"
ASSETS_DIR="$3"
OUT_DIR="$4"

PKG_NAME="horizon-launcher"
ARCH="amd64"
DEB_FILE="${OUT_DIR}/${PKG_NAME}_${VERSION}_${ARCH}.deb"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

ROOT="${WORK}/${PKG_NAME}_${VERSION}_${ARCH}"
mkdir -p \
  "${ROOT}/DEBIAN" \
  "${ROOT}/usr/bin" \
  "${ROOT}/usr/share/applications" \
  "${ROOT}/usr/share/icons/hicolor"

install -m 0755 "$BINARY" "${ROOT}/usr/bin/horizon-launcher"
install -m 0644 "${ASSETS_DIR}/horizon-launcher.desktop" "${ROOT}/usr/share/applications/horizon-launcher.desktop"

if [[ -d "${ASSETS_DIR}/hicolor" ]]; then
  cp -R "${ASSETS_DIR}/hicolor/." "${ROOT}/usr/share/icons/hicolor/"
fi

INSTALLED_SIZE="$(du -sk "${ROOT}/usr" | awk '{print $1}')"

cat > "${ROOT}/DEBIAN/control" <<EOF
Package: ${PKG_NAME}
Version: ${VERSION}
Section: games
Priority: optional
Architecture: ${ARCH}
Installed-Size: ${INSTALLED_SIZE}
Depends: libc6 (>= 2.35), libgcc-s1, libxkbcommon0, libxkbcommon-x11-0, libxcb1
Maintainer: huanhoahongso3-collab <huanhoahongso3-collab@users.noreply.github.com>
Homepage: https://github.com/SSIT2051/horizon-new-crack-
Description: Horizon Offline Launcher
 Install, prepare and play Horizon (Minecraft: Java Edition 26.3 rewritten
 in Rust). Repackaged automatically from upstream Linux x86_64 releases.
EOF

mkdir -p "$OUT_DIR"
rm -f "$DEB_FILE"
# Use xz instead of Ubuntu 22.04's default zstd so Gemfury and older Debian tools can index it.
dpkg-deb -Zxz --build --root-owner-group "$ROOT" "$DEB_FILE"

echo "Built ${DEB_FILE}"
dpkg-deb --info "$DEB_FILE"
