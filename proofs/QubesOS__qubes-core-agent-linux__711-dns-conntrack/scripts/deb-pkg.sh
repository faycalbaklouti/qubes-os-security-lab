#!/bin/bash
set -euo pipefail
repo=$1; ref=$2; suffix=$3; out=$4
src=$(mktemp -d /var/tmp/build-src-XXXXXX)
trap 'rm -rf "$src"' EXIT
mkdir -p "$out"
git -C "$repo" archive "$ref" | tar -C "$src" -xf -
git -C "$repo" rev-parse "$ref" > "$out/SOURCE_COMMIT"
git -C "$repo" rev-parse "$ref^{tree}" > "$out/SOURCE_TREE"
{
echo "## $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ref=$ref commit=$(cat "$out/SOURCE_COMMIT") version suffix=$suffix"
podman run --rm -e SUFFIX="$suffix" -v "$src":/src:ro -v "$out":/out docker.io/library/debian:13 bash -c '
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
apt-get -qq update >/dev/null
apt-get -qq -y install --no-install-recommends ca-certificates build-essential devscripts equivs >/out/apt-base.log 2>&1
cp -a /src /b
install -m 644 /b/package-managers/apt-qubes-archive-keyring-4.3.gpg /usr/share/keyrings/qubes-archive-keyring-4.3.gpg
echo "deb [arch=amd64 signed-by=/usr/share/keyrings/qubes-archive-keyring-4.3.gpg] https://deb.qubes-os.org/r4.3/vm trixie main" > /etc/apt/sources.list.d/qubes.list
apt-get -qq update
cd /b
v=$(dpkg-parsechangelog -S Version)
sed -i "1s/($v)/($v+deb13u1+$SUFFIX)/" debian/changelog
echo "## image: $(. /etc/os-release; echo "$PRETTY_NAME"); building $(dpkg-parsechangelog -S Version); debian/patches/series: $(cat debian/patches/series 2>/dev/null | tr "\n" " ")"
apt-get -y build-dep ./ > /out/builddep.log 2>&1 || { echo BUILDDEP_FAILED; tail -20 /out/builddep.log; exit 1; }
dpkg-buildpackage -us -uc -b > /out/dpkg-buildpackage.log 2>&1 && echo DEBBUILD_OK || { echo DEBBUILD_FAILED; tail -40 /out/dpkg-buildpackage.log; exit 1; }
cp ../*.deb /out/
cd /out && sha256sum *.deb > SHA256SUMS && ls *.deb
dpkg-deb --fsys-tarfile qubes-core-agent-networking_*.deb | tar -xOf - ./usr/lib/qubes/qubes-setup-dnat-to-ns | sha256sum
'
} 2>&1 | tee "$out/build.log"
