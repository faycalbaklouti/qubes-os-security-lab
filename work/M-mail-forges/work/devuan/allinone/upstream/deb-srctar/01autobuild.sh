#!/usr/bin/env bash
set -euo pipefail

SRC_DIR="./dontneedchange"
BUILD_DIR="/tmp/autobuild"
LOG_PREFIX="[autobuild]"


if [ -d "$BUILD_DIR" ];then
	rm -rf "${BUILD_DIR}"
fi

mkdir -p "$BUILD_DIR"


declare -A MAPPINGS=(
	["qubes-core-vchan-xen-4.2.8"]="libvchan-xen_4.2.8.orig.tar.gz"
	["qubes-vmm-xen-guest-5.0.4-1"]="xen-guest_5.0.4.orig.tar.gz"
	["qubes-app-linux-pdf-converter-2.1.26"]="qubes-pdf-converter_2.1.26.orig.tar.gz"
	["qubes-app-linux-img-converter-1.2.19"]="qubes-img-converter_1.2.19.orig.tar.gz"
	["qubes-gui-common-4.3.1"]="qubes-gui-common_4.3.1.orig.tar.gz"
  #~ ["qubes-repo-templates-4.3.2"]="qubes-repo-templates_4.3.2.orig.tar.gz"
)

echo "$LOG_PREFIX scanning source dir: $SRC_DIR"

shopt -s nullglob

for path in "$SRC_DIR"/*; do
  name="$(basename "$path")"
  target_name=""


  if [[ -n "${MAPPINGS[$name]-}" ]]; then
    target_name="${MAPPINGS[$name]}"
  else

    base_no_tgz="${name%.tar.gz}"
    if [[ -n "${MAPPINGS[$base_no_tgz]-}" ]]; then
      target_name="${MAPPINGS[$base_no_tgz]}"
    fi
  fi


  if [[ -z "$target_name" ]]; then

    raw="${name%.tar.gz}"
    if [[ "$raw" == *-* ]]; then
      pkg="${raw%-*}"
      ver="${raw##*-}"
      target_name="${pkg}_${ver}.orig.tar.gz"
    else

      target_name="${raw}.orig.tar.gz"
    fi
  fi

  src="$path"
  dest="$BUILD_DIR/$target_name"

  echo "$LOG_PREFIX copying $src -> $dest"
  cp -a "$src" "$dest"

done


cd "$BUILD_DIR"


for archive in ./*.tar.gz; do
  [[ -e "$archive" ]] || continue
  echo "$LOG_PREFIX extracting $archive"
  tar -xzf "$archive"
done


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
