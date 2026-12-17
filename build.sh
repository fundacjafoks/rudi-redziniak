#!/usr/bin/env bash
set -Eeuo pipefail

GODOT_VERSION="4.8"
GODOT_RELEASE="${GODOT_VERSION}-stable"
GODOT_BIN="Godot_v${GODOT_RELEASE}_linux.x86_64"
GODOT_ZIP="godot-${GODOT_RELEASE}-linux.x86_64.zip"
TEMPLATE_ZIP="export_templates.tpz"
TEMPLATE_DIR="$HOME/.local/share/godot/export_templates/${GODOT_VERSION}.stable"
TEMPLATE_TMP="$HOME/godot-export-templates-${GODOT_VERSION}"

echo "==> Pobieranie Godot ${GODOT_RELEASE}"
curl -fL --retry 3 --retry-delay 2 \
  "https://downloads.godotengine.org/?flavor=stable&platform=linux.64&slug=linux.x86_64.zip&version=${GODOT_VERSION}" \
  -o "${GODOT_ZIP}"

unzip -oq "${GODOT_ZIP}"
test -f "${GODOT_BIN}"
chmod +x "${GODOT_BIN}"
"./${GODOT_BIN}" --version

echo "==> Pobieranie szablonów eksportu Godot ${GODOT_RELEASE}"
curl -fL --retry 3 --retry-delay 2 \
  "https://downloads.godotengine.org/?flavor=stable&platform=templates&slug=export_templates.tpz&version=${GODOT_VERSION}" \
  -o "${TEMPLATE_ZIP}"

rm -rf "${TEMPLATE_TMP}" "${TEMPLATE_DIR}"
mkdir -p "${TEMPLATE_TMP}" "${TEMPLATE_DIR}"
unzip -oq "${TEMPLATE_ZIP}" -d "${TEMPLATE_TMP}"

if [ -d "${TEMPLATE_TMP}/templates" ]; then
  cp -a "${TEMPLATE_TMP}/templates/." "${TEMPLATE_DIR}/"
else
  cp -a "${TEMPLATE_TMP}/." "${TEMPLATE_DIR}/"
fi

if [ -f "${TEMPLATE_DIR}/version.txt" ]; then
  TEMPLATE_VERSION="$(head -n 1 "${TEMPLATE_DIR}/version.txt" | tr -d '\r')"
  echo "==> Wersja szablonów: ${TEMPLATE_VERSION}"
  if [ "${TEMPLATE_VERSION}" != "${GODOT_VERSION}.stable" ]; then
    echo "ERROR: Szablony eksportu nie pasują do Godot ${GODOT_RELEASE}."
    exit 1
  fi
fi

test -f "${TEMPLATE_DIR}/web_release.zip"
test -f "${TEMPLATE_DIR}/web_debug.zip"

echo "==> Import zasobów projektu"
"./${GODOT_BIN}" --headless --editor --path . --import --quit

echo "==> Eksport presetu Web do build/web/index.html"
mkdir -p build/web
"./${GODOT_BIN}" --headless --path . --export-release "Web" build/web/index.html

test -s build/web/index.html
echo "==> SUKCES: build/web/index.html został utworzony"
