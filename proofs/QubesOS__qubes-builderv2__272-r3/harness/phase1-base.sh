#!/bin/bash
# Phase 1 of the end-to-end check for QubesOS/qubes-builderv2#272 (revision):
# build example-advanced and dummy-psu once for host-fc41 with stock
# qubes-builderv2 (main 12fc331), local executor, inside qubesos-ci:latest.
# Later phases sign copies of these artifacts with each builder tree.
set -euo pipefail
W=/w
mkdir -p "$W/logs" "$W/home" "$W/src"
exec > >(tee -a "$W/logs/phase1-base.log") 2>&1

echo "=== qubes-builderv2#272 revision: phase 1, base build with stock main ==="
echo "Date (UTC): $(date -u +%FT%TZ)"
echo "Container: registry.gitlab.com/qubesos/docker-images/qubesos-ci:latest ($(cat /etc/fedora-release))"
echo "Host kernel boot_id: $(cat /proc/sys/kernel/random/boot_id)"

dnf install -y -q mock rpm-build rpm-sign createrepo_c gnupg2 git sudo \
    python3-click python3-docker python3-jinja2-cli python3-lxml \
    python3-packaging python3-pathspec python3-podman python3-pyyaml \
    python3-dateutil m4 openssl rsync tree >/dev/null
rpm -q rpm-build rpm-sign createrepo_c gnupg2 mock python3

if [ ! -d "$W/src/stock/.git" ]; then
    git clone -q https://github.com/QubesOS/qubes-builderv2 "$W/src/stock"
fi
git -C "$W/src/stock" checkout -q 12fc331b832e7384ceeba902a2af6978464857cc
git -C "$W/src/stock" submodule update -q --init
echo "stock tree: $(git -C "$W/src/stock" rev-parse HEAD)"

export GNUPGHOME="$W/gpg" HOME="$W/home"
if [ ! -d "$GNUPGHOME" ]; then
    mkdir -m 700 "$GNUPGHOME"
    gpg --batch --passphrase '' --quick-gen-key \
        'Qubes Builder E2E <builder@qubes.local>' rsa3072 sign never
fi
FPR=$(gpg --batch --with-colons --list-secret-keys | awk -F: '/^fpr/ {print $10; exit}')
echo "Signing key fingerprint: $FPR"

cat > "$W/builder.yml" <<EOF
git:
  baseurl: https://github.com
  prefix: QubesOS/qubes-
  branch: main
  maintainers:
    - '0064428F455451B3EBE78A7F063938BA42CFA724'
    - '274E12AB03F2FE293765FC06DA0434BC706E1FCF'
    - '77EEEF6D0386962AEA8CF84A9B8273F80AC219E6'
    - '9FA64B92F95E706BF28E2CA6484010B5CDC576E2'
qubes-release: r4.3
gpg-client: gpg
sign-key:
  rpm: $FPR
distributions:
  - host-fc41
components:
  - example-advanced:
      url: https://github.com/fepitre/qubes-example-advanced
      branch: main
      maintainers:
        - '77EEEF6D0386962AEA8CF84A9B8273F80AC219E6'
  - dummy-psu
less-secure-signed-commits-sufficient:
  - example-advanced
repository-publish:
  components: current-testing
executor:
  type: local
EOF
cat "$W/builder.yml"

cd "$W/src/stock"
./qb --builder-conf "$W/builder.yml" --option artifacts-dir="$W/base-artifacts" \
    package fetch prep build
echo "phase 1 rc=$?"
find "$W/base-artifacts/components" -path '*/build/rpm/*' \( -name '*.rpm' -o -name '*.buildinfo' \) | sort
for b in $(find "$W/base-artifacts/components" -path '*/build/rpm/*.buildinfo' | sort); do
    echo "--- $b"
    sed -n '/^Checksums-Sha256:/,$p' "$b"
    echo "files present next to it:"; ls "$(dirname "$b")"
done
echo "PHASE1_DONE"
