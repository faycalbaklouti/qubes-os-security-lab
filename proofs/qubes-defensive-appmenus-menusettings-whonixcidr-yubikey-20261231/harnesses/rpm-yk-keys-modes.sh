#!/bin/bash
## Build the qubes-yubikey-dom0 package of a checkout and list the modes of
## the files below /etc/qubes/yk-keys.
## Usage: rpm-yk-keys-modes.sh CHECKOUT
set -o errexit
set -o nounset
set -o pipefail

checkout="$(cd "${1}" && pwd)"
scratch="$(mktemp --directory /tmp/rpm-yk.XXXXXX)"
trap 'rm --recursive --force -- "${scratch}"' EXIT

version="1.3.2"
mkdir --parents -- "${scratch}/rpm/SOURCES" "${scratch}/rpm/SPECS" "${scratch}/src/qubes-yubikey-dom0-${version}"
cp --archive -- "${checkout}/bin" "${checkout}/etc" "${checkout}/README.md" \
  "${scratch}/src/qubes-yubikey-dom0-${version}/"
tar --create --gzip --directory "${scratch}/src" \
  --file "${scratch}/rpm/SOURCES/qubes-yubikey-dom0-${version}.tar.gz" \
  "qubes-yubikey-dom0-${version}"
sed -e "s/@VERSION@/${version}/" -e "s/@CHANGELOG@//" \
  "${checkout}/rpm_spec/qubes-yubikey-dom0.spec.in" \
  > "${scratch}/rpm/SPECS/qubes-yubikey-dom0.spec"
rpmbuild --quiet --define "_topdir ${scratch}/rpm" -bb \
  "${scratch}/rpm/SPECS/qubes-yubikey-dom0.spec" >/dev/null 2>&1
rpm -qlvp "${scratch}"/rpm/RPMS/noarch/qubes-yubikey-dom0-*.rpm \
  | grep -E ' /etc/qubes/yk-keys(/|$)' \
  | awk '{ print $1, $3, $4, $9 }'
