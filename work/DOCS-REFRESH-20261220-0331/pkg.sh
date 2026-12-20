#!/bin/sh
W=/srv/lanes/DOCS-REFRESH-20261220-0331/work
for repo in current current-testing security-testing; do
  u=https://yum.qubes-os.org/r4.3/$repo/dom0/fc41/rpm/
  curl -s --max-time 60 "$u" > $W/pkg/pkg-$repo.html
  for p in kernel kernel-latest kernel-612 python3-qubesadmin qubes-core-admin-client qubes-db qubes-core-dom0 qubes-core-dom0-linux qubes-gui-daemon xen-hypervisor fwupd-qubes-dom0; do
    v=$(grep -oE "href=\"$p-[0-9][^\"]*\.(x86_64|noarch)\.rpm\"" $W/pkg/pkg-$repo.html | sed 's/href="//;s/"$//' | sort -V | tail -2 | tr '\n' ' ')
    echo "$repo $p: ${v:-none}"
  done
done
echo "== templates"
for repo in templates-community templates-community-testing templates-itl templates-itl-testing; do
  curl -s --max-time 60 https://yum.qubes-os.org/r4.3/$repo/rpm/ > $W/pkg/tpl-$repo.html
  echo "$repo: $(grep -oE 'qubes-template-archlinux[^"<]*\.rpm' $W/pkg/tpl-$repo.html | sort -uV | tail -3 | tr '\n' ' ')"
done
echo "== secpack"; git ls-remote https://github.com/QubesOS/qubes-secpack.git refs/heads/main
echo "== xsa"; curl -s --max-time 60 https://xenbits.xen.org/xsa/ | grep -oE 'XSA-[0-9]+' | sort -t- -k2 -n | uniq | tail -3
