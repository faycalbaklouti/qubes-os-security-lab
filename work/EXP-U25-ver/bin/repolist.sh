#!/bin/bash
# EXP-U25-ver: what the official repositories ship (dom0), read-only listing
echo "## where: host=$(hostname) date=$(date -u +%FT%TZ)"
for rel in r4.3 r4.2; do
  case $rel in r4.3) fc=fc41;; r4.2) fc=fc37;; esac
  for repo in current current-testing security-testing; do
    url=https://yum.qubes-os.org/$rel/$repo/dom0/$fc/rpm/
    echo "### $url"
    curl -sS --max-time 60 "$url" | grep -o -E 'href="(lvm2-[0-9][^"]*|qubes-dist-upgrade-[^"]*|qubes-core-dom0-linux-[0-9][^"]*|qubes-utils-[0-9][^"]*|qubes-core-dom0-[0-9][^"]*)"' | sed -e 's/href=//' -e 's/"//g' | sort -V | tail -12
  done
done
echo "### qubes-lvm2 main: commit messages"
cd /srv/qubes-lab/runs/EXP-U25-ver/src/qubes-lvm2 && git log -4 --format='--- %h %cI %an%n%s%n%b' origin/main | head -60
