#!/usr/bin/env bash
set -euo pipefail

SRC_DIR="./needdevuan-qports"
BUILD_DIR="/tmp/manbuild"
LOG_PREFIX="[manbuild]"

shopt -s nullglob



if [ -d "${BUILD_DIR}" ]; then
  cd "${BUILD_DIR}"
else
  echo "$LOG_PREFIX ${BUILD_DIR} not find"
  exit 1
fi


for srcdir in */; do
  [[ -d "$srcdir" ]] || continue

  if [[ "$srcdir" == _* || "$srcdir" == .* ]]; then
    continue
  fi
  echo "$LOG_PREFIX building in $srcdir"
  pushd "$srcdir" > /dev/null || continue



  if command -v debuild >/dev/null 2>&1; then
    if ! debuild -uc -us; then
    echo "$LOG_PREFIX debuild failed for $srcdir"
    fi
  else
    echo "$LOG_PREFIX ERROR: debuild not found. Install devscripts."
    popd > /dev/null
    exit 1
  fi

  popd > /dev/null
done


DEB_DIR="${BUILD_DIR}/getdeb"
if [ -d "$DEB_DIR" ];then
	rm -rf "${DEB_DIR}"
fi

mkdir -p "$DEB_DIR"

for archive in "${BUILD_DIR}"/*.deb; do
  [[ -e "$archive" ]] || continue
  echo "$LOG_PREFIX cp $archive ${DEB_DIR}"
  cp "$archive" "${DEB_DIR}/"
done




echo "$LOG_PREFIX done"
