#!/bin/bash
# Build the qubes-core-agent RPMs from one git ref with rpm_spec/core-agent.spec.in, in the Fedora 44 CI image.
set -euo pipefail
repo=$1; ref=$2; rel=$3; out=$4
src=$(mktemp -d /var/tmp/rcal704-src-XXXXXX)
trap 'rm -rf "$src"' EXIT
mkdir -p "$out"
git -C "$repo" archive "$ref" | tar -C "$src" -xf -
git -C "$repo" rev-parse "$ref" > "$out/SOURCE_COMMIT"
git -C "$repo" rev-parse "$ref^{tree}" > "$out/SOURCE_TREE"
{
echo "## $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ref=$ref commit=$(cat "$out/SOURCE_COMMIT") tree=$(cat "$out/SOURCE_TREE") release suffix=$rel"
podman run --rm -e REL="$rel" -v "$src":/src:ro -v "$out":/out localhost/rccal-ci-f44b bash -c '
set -euo pipefail
echo "## image: $(cat /etc/fedora-release); $(rpm -q rpm-build gcc qubes-db-devel | tr "\n" " ")"
cp -a /src /b && cd /b && v=$(cat version)
sed -e "s/@VERSION@/$v/g" -e "s/@REL@/1.$REL/g" -e "s/@BACKEND_VMM@/xen/g" -e "s/@CHANGELOG@//" \
    -e "s/^Release:.*/Release:    1.$REL%{?dist}/" rpm_spec/core-agent.spec.in > /tmp/core-agent.spec
dnf -y -q builddep /tmp/core-agent.spec > /out/builddep.log 2>&1 || { echo BUILDDEP_FAILED; tail -20 /out/builddep.log; exit 1; }
mkdir -p ~/rpmbuild/SOURCES
tar -C / --transform "s,^b,qubes-core-agent-$v," -czf ~/rpmbuild/SOURCES/qubes-core-agent-$v.tar.gz b
rpmbuild -bb /tmp/core-agent.spec > /out/rpmbuild.log 2>&1 && echo RPMBUILD_OK || { echo RPMBUILD_FAILED; tail -30 /out/rpmbuild.log; exit 1; }
find ~/rpmbuild/RPMS -name "*.rpm" ! -name "*debug*" -exec cp {} /out/ \;
cd /out && sha256sum *.rpm > SHA256SUMS && ls *.rpm
'
} 2>&1 | tee "$out/build.log"
