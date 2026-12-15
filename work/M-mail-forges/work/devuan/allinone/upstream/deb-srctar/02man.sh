#!/usr/bin/env bash
set -euo pipefail

SRC_DIR="./needdevuan-qports"
BUILD_DIR="/tmp/manbuild"
LOG_PREFIX="[manbuild]"


if [ -d "$BUILD_DIR" ];then
	rm -rf "${BUILD_DIR}"
fi

mkdir -p "$BUILD_DIR"



declare -A MAPPINGS=(
	["qubes-core-qubesdb-4.3.3"]="qubesdb_4.3.3.orig.tar.gz"
	["qubes-core-agent-linux-4.3.46"]="qubes-core-agent_4.3.46.orig.tar.gz"
	["qubes-gui-agent-linux-4.3.18"]="qubes-gui-agent_4.3.18.orig.tar.gz"
	["qubes-linux-utils-4.3.17"]="qubes-utils_4.3.17.orig.tar.gz"
	["qubes-core-qrexec-4.3.12"]="qubes-core-qrexec_4.3.12.orig.tar.gz"
	["qubes-app-linux-usb-proxy-4.3.6"]="qubes-app-linux-usb-proxy_4.3.6.orig.tar.gz"
	["qubes-app-linux-input-proxy-1.0.46"]="qubes-input-proxy_1.0.46.orig.tar.gz"
	["qubes-app-linux-split-gpg-2.0.84"]="qubes-gpg-split_2.0.84.orig.tar.gz"
	["qubes-app-shutdown-idle-1.0.13"]="qubes-app-shutdown-idle_1.0.13.orig.tar.gz"
	["qubes-meta-packages-4.3.7"]="qubes-meta-packages_4.3.7.orig.tar.gz"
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

  # <pkg>_<version>.orig.tar.gz
  if [[ -z "$target_name" ]]; then

    #  qubes-foo-1.2.3 -> qubes-foo_1.2.3.orig.tar.gz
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


echo "$LOG_PREFIX extract done"
