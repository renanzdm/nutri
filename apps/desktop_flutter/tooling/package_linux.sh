#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
BUNDLE_DIR="${APP_DIR}/build/linux/x64/release/bundle"
DIST_DIR="${APP_DIR}/dist/linux"
VERSION="$(sed -nE 's/^version: ([^+ ]+).*/\1/p' "${APP_DIR}/pubspec.yaml")"

if [[ ! -d "${BUNDLE_DIR}" ]]; then
  echo "Bundle Linux não encontrado: ${BUNDLE_DIR}" >&2
  echo "Execute o build Linux antes de empacotar." >&2
  exit 1
fi

rm -rf "${DIST_DIR}"
mkdir -p "${DIST_DIR}"
STAGING_DIR="$(mktemp -d)"
APP_DIR_STAGE="${STAGING_DIR}/usr/lib/nutribovinos"
ICON_DIR="${STAGING_DIR}/usr/share/icons/hicolor/512x512/apps"
DESKTOP_DIR="${STAGING_DIR}/usr/share/applications"
DEBIAN_DIR="${STAGING_DIR}/DEBIAN"
mkdir -p "${APP_DIR_STAGE}" "${ICON_DIR}" "${DESKTOP_DIR}" "${DEBIAN_DIR}"
cp -a "${BUNDLE_DIR}/." "${APP_DIR_STAGE}/"
cp "${APP_DIR}/assets/branding/boi888_app_icon.png" \
  "${ICON_DIR}/com.nutribovinos.desktop.png"

cat > "${DEBIAN_DIR}/control" <<EOF
Package: nutribovinos
Version: ${VERSION}
Section: science
Priority: optional
Architecture: amd64
Maintainer: NutriBovinos
Description: Nutrição de precisão para bovinos
 Aplicativo desktop para cálculo e formulação nutricional de bovinos.
EOF

printf '%s\n' \
  '[Desktop Entry]' \
  'Name=NutriBovinos' \
  'Comment=Nutrição de precisão para bovinos' \
  'Exec=/usr/lib/nutribovinos/nutribovinos' \
  'Icon=com.nutribovinos.desktop' \
  'Terminal=false' \
  'Type=Application' \
  'Categories=Science;Office;' \
  > "${DESKTOP_DIR}/com.nutribovinos.desktop"

dpkg-deb --build "${STAGING_DIR}" \
  "${DIST_DIR}/nutribovinos_${VERSION}_amd64.deb" >/dev/null
tar -C "${STAGING_DIR}" -czf \
  "${DIST_DIR}/nutribovinos_${VERSION}_linux-x64.tar.gz" .

if command -v appimagetool >/dev/null 2>&1; then
  APP_IMAGE_DIR="${STAGING_DIR}/AppDir"
  mkdir -p "${APP_IMAGE_DIR}/usr/lib" "${APP_IMAGE_DIR}/usr/share/applications" \
    "${APP_IMAGE_DIR}/usr/share/icons/hicolor/512x512/apps"
  cp -a "${BUNDLE_DIR}" "${APP_IMAGE_DIR}/usr/lib/nutribovinos"
  cp "${APP_DIR}/assets/branding/boi888_app_icon.png" \
    "${APP_IMAGE_DIR}/com.nutribovinos.desktop.png"
  cp "${DESKTOP_DIR}/com.nutribovinos.desktop" \
    "${APP_IMAGE_DIR}/com.nutribovinos.desktop"
  cp "${DESKTOP_DIR}/com.nutribovinos.desktop" \
    "${APP_IMAGE_DIR}/usr/share/applications/com.nutribovinos.desktop"
  printf '%s\n' \
    '#!/usr/bin/env bash' \
    'HERE="$(dirname "$(readlink -f "${0}")")"' \
    'exec "${HERE}/usr/lib/nutribovinos/nutribovinos" "$@"' \
    > "${APP_IMAGE_DIR}/AppRun"
  chmod +x "${APP_IMAGE_DIR}/AppRun"
  appimagetool "${APP_IMAGE_DIR}" \
    "${DIST_DIR}/nutribovinos-${VERSION}-x86_64.AppImage" >/dev/null
else
  echo "appimagetool não encontrado; AppImage não foi gerado." >&2
fi

echo "Pacotes gerados em: ${DIST_DIR}"
