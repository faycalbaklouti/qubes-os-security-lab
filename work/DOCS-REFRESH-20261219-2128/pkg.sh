#!/bin/sh
for repo in current current-testing security-testing; do
  u=https://yum.qubes-os.org/r4.3/$repo/dom0/fc41/rpm/
  curl -s --max-time 60 "$u" > /srv/lanes/DOCS-REFRESH-20261219-2128/work/pkg/pkg-$repo.html
  for p in kernel kernel-latest kernel-612 python3-qubesadmin qubes-core-admin-client qubes-db qubes-core-dom0 qubes-core-dom0-linux qubes-gui-daemon xen-hypervisor fwupd-qubes-dom0; do
    v=$(grep -oE "href=\"$p-[0-9][^\"]*\.(x86_64|noarch)\.rpm\"" /srv/lanes/DOCS-REFRESH-20261219-2128/work/pkg/pkg-$repo.html | sed 's/href="//;s/"$//' | sort -V | tail -2 | tr '\n' ' ')
    echo "$repo $p: ${v:-none}"
  done
done
echo "== secpack"; git ls-remote https://github.com/QubesOS/qubes-secpack.git refs/heads/main
echo "== xsa"; curl -s --max-time 60 https://xenbits.xen.org/xsa/ | grep -oE 'XSA-[0-9]+' | sort -t- -k2 -n | uniq | tail -3