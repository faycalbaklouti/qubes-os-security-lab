#!/bin/bash
# Build the anti-evil-maid RPM from the branch and from the branch with its commits reverted, in Fedora 41
# (the base of the Qubes 4.3 dom0), then compare the reverted payload with the signed stock package.
set -euo pipefail
E=/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-antievilmaid/e2e
for v in pr revert; do
  podman run --rm -v $E:$E:Z -w $E registry.fedoraproject.org/fedora:41 bash -ec "
    dnf -y -q install rpm-build >/dev/null 2>&1
    mkdir -p /root/rpmbuild/SOURCES && cp src/$v/anti-evil-maid-4.2.1.tar.gz /root/rpmbuild/SOURCES/
    rpmbuild -bb --quiet src/$v/anti-evil-maid.spec
    mkdir -p rpms/built-$v && cp /root/rpmbuild/RPMS/noarch/*.rpm rpms/built-$v/"
done
cd rpms
sha256sum built-*/*.rpm
echo "== commits: pr $(cat ../src/pr/COMMIT) revert $(cat ../src/revert/COMMIT)"
for p in anti-evil-maid-4.2.1-1.fc41.noarch.rpm built-revert/*.rpm built-pr/*.rpm; do
  rpm -qp --qf '[%{FILEDIGESTS} %{FILENAMES}\n]' $p 2>/dev/null | sort -k2 > $p.files; done
echo "== stock vs reverted payload (file digests):"; diff anti-evil-maid-4.2.1-1.fc41.noarch.rpm.files built-revert/*.files && echo IDENTICAL
echo "== stock vs pr payload:"; diff anti-evil-maid-4.2.1-1.fc41.noarch.rpm.files built-pr/*.files | grep '^[<>]' | awk '{print $1, $3}'
echo BUILD-DONE
