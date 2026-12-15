#!/bin/bash
set -u
W=/srv/qubes-lab/runs/EXP-U25-ver
echo "## where: host_boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
cat > $W/work/repoq-inner.sh <<'EOF'
set -u
dnf -q -y install dnf-plugins-core >/dev/null 2>&1
rpm --import /work/keys/qubes-release-4.3-signing-key.asc
q() {
  rel=$1; repo=$2; fc=$3; shift 3
  url=https://yum.qubes-os.org/r$rel/$repo/dom0/$fc/
  for p in "$@"; do
    v=$(dnf -q repoquery --disablerepo='*' --repofrompath=x,$url --enablerepo=x --setopt=x.gpgcheck=0 --latest-limit=1 --qf '%{name}-%{version}-%{release}\n' "$p" 2>/dev/null | sort -u | tail -1)
    echo "r$rel $repo $fc: $p -> ${v:-(none)}"
  done
}
for repo in current current-testing security-testing; do
  q 4.3 $repo fc41 qubes-dist-upgrade qubes-core-dom0-linux qubes-utils qubes-core-dom0 lvm2
done
for repo in current current-testing security-testing; do
  q 4.2 $repo fc37 qubes-dist-upgrade lvm2
done
EOF
podman run --rm -v $W:/work:Z fedora:41 bash /work/work/repoq-inner.sh
echo "REPOQ_DONE"
