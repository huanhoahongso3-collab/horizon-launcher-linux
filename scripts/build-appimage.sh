#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 4 ]]; then
  echo "Usage: $0 BINARY VERSION ASSETS_DIR OUT_DIR" >&2
  exit 1
fi

BINARY="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
VERSION="$2"
ASSETS_DIR="$(cd "$3" && pwd)"
OUT_DIR="$(mkdir -p "$4" && cd "$4" && pwd)"
APPIMAGE_FILE="${OUT_DIR}/horizon-launcher-linux-x86_64.AppImage"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

APPDIR="${WORK}/AppDir"
mkdir -p \
  "${APPDIR}/usr/bin" \
  "${APPDIR}/usr/lib" \
  "${APPDIR}/usr/share/applications" \
  "${APPDIR}/usr/share/icons/hicolor"

install -m 0755 "$BINARY" "${APPDIR}/usr/bin/horizon-launcher"
install -m 0644 "${ASSETS_DIR}/horizon-launcher.desktop" "${APPDIR}/horizon-launcher.desktop"
install -m 0644 "${ASSETS_DIR}/horizon-launcher.desktop" "${APPDIR}/usr/share/applications/horizon-launcher.desktop"

if [[ -d "${ASSETS_DIR}/hicolor" ]]; then
  cp -R "${ASSETS_DIR}/hicolor/." "${APPDIR}/usr/share/icons/hicolor/"
fi

if [[ -f "${ASSETS_DIR}/hicolor/512x512/apps/horizon.png" ]]; then
  cp "${ASSETS_DIR}/hicolor/512x512/apps/horizon.png" "${APPDIR}/horizon.png"
  ln -sf horizon.png "${APPDIR}/.DirIcon"
elif [[ -f "${ASSETS_DIR}/hicolor/256x256/apps/horizon.png" ]]; then
  cp "${ASSETS_DIR}/hicolor/256x256/apps/horizon.png" "${APPDIR}/horizon.png"
  ln -sf horizon.png "${APPDIR}/.DirIcon"
fi

cat > "${APPDIR}/AppRun" <<'EOF'
#!/bin/sh
here=$(dirname "$(readlink -f "$0")")
exec "$here/usr/bin/horizon-launcher" "$@"
EOF
chmod 0755 "${APPDIR}/AppRun"

system_library() {
  case "$(basename "$1")" in
    libc.so.* | libm.so.* | libpthread.so.* | libdl.so.* | librt.so.* | libresolv.so.* | \
      libnss_*.so.* | libutil.so.* | libanl.so.* | ld-linux*.so.* | libgcc_s.so.*) return 0 ;;
    libGL.so.* | libGLX.so.* | libEGL.so.* | libOpenGL.so.* | libGLdispatch.so.* | \
      libglapi.so.* | libvulkan.so.* | libdrm.so.* | libgbm.so.* | libva.so.* | \
      libvdpau.so.*) return 0 ;;
    libdbus-1.so.* | libsystemd.so.* | libudev.so.*) return 0 ;;
    libasound.so.*) return 0 ;;
  esac
  return 1
}

todo=("${APPDIR}/usr/bin/horizon-launcher")
seen=" "
while [[ ${#todo[@]} -gt 0 ]]; do
  elf="${todo[0]}"
  todo=("${todo[@]:1}")
  while read -r _ arrow path _; do
    [[ "$arrow" == "=>" && -f "$path" ]] || continue
    base="$(basename "$path")"
    system_library "$path" && continue
    [[ "$seen" == *" ${base} "* ]] && continue
    seen+="${base} "
    cp -L "$path" "${APPDIR}/usr/lib/${base}"
    todo+=("${APPDIR}/usr/lib/${base}")
  done < <(ldd "$elf")
done

command -v patchelf >/dev/null || { echo "error: patchelf is required" >&2; exit 1; }
patchelf --set-rpath '$ORIGIN/../lib' "${APPDIR}/usr/bin/horizon-launcher"
for lib in "${APPDIR}"/usr/lib/*.so*; do
  if [[ -e "$lib" ]]; then
    patchelf --set-rpath '$ORIGIN' "$lib"
  fi
done

missing="$(ldd "${APPDIR}/usr/bin/horizon-launcher" | grep "not found" || true)"
if [[ -n "$missing" ]]; then
  echo "error: missing shared libraries:" >&2
  echo "$missing" >&2
  exit 1
fi

TOOL="${APPIMAGETOOL:-}"
if [[ -z "$TOOL" ]]; then
  TOOL="${WORK}/appimagetool"
  URL="https://github.com/AppImage/appimagetool/releases/download/1.9.1/appimagetool-x86_64.AppImage"
  SHA256="ed4ce84f0d9caff66f50bcca6ff6f35aae54ce8135408b3fa33abfc3cb384eb0"
  curl -fsSL -o "$TOOL" "$URL"
  chmod 0755 "$TOOL"
  echo "${SHA256}  ${TOOL}" | sha256sum -c -
fi

rm -f "$APPIMAGE_FILE"
ARCH=x86_64 "$TOOL" --appimage-extract-and-run --no-appstream "$APPDIR" "$APPIMAGE_FILE"
chmod 0755 "$APPIMAGE_FILE"

got="$("$APPIMAGE_FILE" --appimage-extract-and-run --version)"
if [[ "$got" != "horizon-launcher ${VERSION}" ]]; then
  echo "error: expected 'horizon-launcher ${VERSION}', got '${got}'" >&2
  exit 1
fi

echo "Built ${APPIMAGE_FILE} (${got})"
