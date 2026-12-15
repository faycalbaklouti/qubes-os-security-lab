#!/bin/bash
echo "## where: host=$(hostname) date=$(date -u +%FT%TZ)"
for rel in r4.3 r4.2; do
  case $rel in r4.3) fc=fc41;; r4.2) fc=fc37;; esac
  for repo in current current-testing security-testing; do
    url=https://yum.qubes-os.org/$rel/$repo/dom0/$fc/rpm/
    page=$(curl -sS --max-time 90 "$url")
    echo "### $url ($(echo "$page" | grep -c 'href=') links)"
    for p in 'lvm2-[0-9]' 'qubes-dist-upgrade-' 'qubes-core-dom0-linux-[0-9]' 'qubes-core-dom0-[0-9]'; do
      echo "$page" | grep -o -E "href=\"$p[^\"]*(x86_64|noarch)\.rpm\"" | sed -e 's/href=//' -e 's/"//g' | sort -V | tail -3
    done
  done
done
