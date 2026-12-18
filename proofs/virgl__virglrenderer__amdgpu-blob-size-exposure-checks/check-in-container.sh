#!/bin/sh
# Runs inside a distribution's container image: installs that distribution's
# virglrenderer package and reports whether its library has the amdgpu renderer.
set -u
case "$1" in
  arch)   pacman -Sy --noconfirm virglrenderer binutils >/tmp/install.log 2>&1; pacman -Q virglrenderer ;;
  fedora) dnf -y -q install virglrenderer binutils >/tmp/install.log 2>&1; rpm -q virglrenderer ;;
  debian) apt-get -qq update >/tmp/install.log 2>&1; apt-get -qq -y install libvirglrenderer1 binutils >>/tmp/install.log 2>&1; dpkg-query -W libvirglrenderer1 ;;
esac
grep -E '^(PRETTY_NAME|VERSION_ID)=' /etc/os-release
echo '$ ldconfig -p | grep libvirglrenderer.so.1'
ldconfig -p | grep libvirglrenderer.so.1
lib=$(ldconfig -p | awk '/libvirglrenderer\.so\.1/ {print $NF; exit}')
echo "\$ readelf -d $lib | grep -c 'NEEDED.*libdrm_amdgpu'"
readelf -d "$lib" | grep -c 'NEEDED.*libdrm_amdgpu'
echo "\$ grep -c -a 'DRM_AMDGPU_GEM_MMAP failed' $lib"
grep -c -a 'DRM_AMDGPU_GEM_MMAP failed' "$lib"
