#!/bin/bash
# IF10 / qubes-issues#7628: does each repository named in the dom0 repo files publish a signed repomd.xml?
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
code() { curl -s -o /dev/null -w '%{http_code}' --max-time 30 -L "$1"; }
check_base() { # $1 label, $2 base url ending in /
  local x a
  x=$(code "$2repodata/repomd.xml"); a=$(code "$2repodata/repomd.xml.asc")
  printf '%-48s repomd.xml=%s repomd.xml.asc=%s  %s\n' "$1" "$x" "$a" "$2"
}
first_mirror() { # print first https mirror base from a Fedora metalink, stripped of repodata/repomd.xml
  curl -s --max-time 30 "$1" | grep -o 'https://[^<]*repodata/repomd.xml' | head -n "${2:-1}" | tail -n 1 | sed 's#repodata/repomd.xml$##'
}
echo "== Fedora 41 (dom0 base of R4.3), via the metalinks in fedora.repo.in / fedora-updates.repo.in"
for r in fedora-41 updates-released-f41 fedora-debug-41 updates-released-debug-f41 fedora-source-41 updates-released-source-f41; do
  ml="https://mirrors.fedoraproject.org/metalink?repo=$r&arch=x86_64"
  for n in 1 2 3; do
    b=$(first_mirror "$ml" $n)
    [ -n "$b" ] && check_base "$r mirror$n" "$b"
  done
  echo "   metalink mentions .asc: $(curl -s --max-time 30 "$ml" | grep -c 'repomd.xml.asc')"
done
echo "== Fedora master mirror (dl.fedoraproject.org)"
check_base "fedora-41 dl" "https://dl.fedoraproject.org/pub/fedora/linux/releases/41/Everything/x86_64/os/"
check_base "updates-f41 dl" "https://dl.fedoraproject.org/pub/fedora/linux/updates/41/Everything/x86_64/"
echo "== Qubes dom0 repos (qubes-dom0.repo.in, releasever=4.3, DIST=fc41)"
for r in current current-testing security-testing unstable; do
  check_base "qubes-dom0-$r" "https://yum.qubes-os.org/r4.3/$r/host/fc41/"
  echo "   metalink file: $(code "https://yum.qubes-os.org/r4.3/$r/host/fc41/repodata/repomd.xml.metalink"), mentions .asc: $(curl -s --max-time 30 "https://yum.qubes-os.org/r4.3/$r/host/fc41/repodata/repomd.xml.metalink" | grep -c 'repomd.xml.asc')"
done
echo "== Qubes template repos (r4.3)"
for r in templates-itl templates-itl-testing templates-community templates-community-testing; do
  check_base "$r" "https://yum.qubes-os.org/r4.3/$r/"
done
echo "== Qubes VM repos (fc41 example, for comparison)"
check_base "qubes-vm-r4.3-current-fc41" "https://yum.qubes-os.org/r4.3/current/vm/fc41/"
